// Directory permission regression tests for firestore.rules.
// Run: firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { after, before, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const rules = readFileSync(resolve(root, 'firestore.rules'), 'utf8');

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'demo-prarobdho95',
    firestore: { rules },
  });

  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('users').doc('member1').set({
      email: 'member@example.com',
      role: 'member',
      displayName: 'Member One',
    });
    await db.collection('users').doc('member2').set({
      email: 'other@example.com',
      role: 'member',
      displayName: 'Member Two',
    });
    await db.collection('users').doc('admin1').set({
      email: 'nayeem.ahmad@gmail.com',
      role: 'superadmin',
      displayName: 'Admin',
    });
    await db.collection('users').doc('groupAdmin1').set({
      email: 'ga@example.com',
      role: 'groupAdmin',
      displayName: 'Group Admin',
      group: '6',
    });
  });
});

after(async () => {
  await testEnv?.cleanup();
});

function memberDb() {
  return testEnv
    .authenticatedContext('member1', { email: 'member@example.com' })
    .firestore();
}

function adminDb() {
  return testEnv
    .authenticatedContext('admin1', { email: 'nayeem.ahmad@gmail.com' })
    .firestore();
}

test('signed-in member can list all users for the directory', async () => {
  await assertSucceeds(memberDb().collection('users').get());
});

test('signed-in member can read another member profile', async () => {
  await assertSucceeds(memberDb().collection('users').doc('member2').get());
});

test('signed-in member cannot update another member profile', async () => {
  await assertFails(
    memberDb().collection('users').doc('member2').update({ displayName: 'Hacked' }),
  );
});

test('admin can list all users', async () => {
  await assertSucceeds(adminDb().collection('users').get());
});

test('unauthenticated caller cannot list all users', async () => {
  await assertFails(testEnv.unauthenticatedContext().firestore().collection('users').get());
});

test('unauthenticated caller can look up one user by email', async () => {
  await assertSucceeds(
    testEnv
      .unauthenticatedContext()
      .firestore()
      .collection('users')
      .where('email', '==', 'member@example.com')
      .limit(1)
      .get(),
  );
});

function samplePost(authorUid) {
  return {
    authorUid,
    authorName: 'Author',
    text: 'Hello alumni',
    createdAt: new Date(),
    likedBy: [],
    commentsCount: 0,
    taggedMembers: [],
  };
}

test('signed-in member can read posts', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('post1').set(samplePost('admin1'));
  });
  await assertSucceeds(memberDb().collection('posts').doc('post1').get());
});

test('signed-in member cannot create a post', async () => {
  await assertFails(
    memberDb().collection('posts').add(samplePost('member1')),
  );
});

test('admin can create their own post', async () => {
  await assertSucceeds(adminDb().collection('posts').add(samplePost('admin1')));
});

test('group admin can create their own post', async () => {
  const db = testEnv
    .authenticatedContext('groupAdmin1', { email: 'ga@example.com' })
    .firestore();
  await assertSucceeds(db.collection('posts').add(samplePost('groupAdmin1')));
});

test('signed-in member can read Home content', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('home').set({
      sections: [],
    });
  });
  await assertSucceeds(memberDb().collection('siteContent').doc('home').get());
});

test('unauthenticated caller cannot read Home content', async () => {
  await assertFails(
    testEnv.unauthenticatedContext().firestore().collection('siteContent').doc('home').get(),
  );
});

test('signed-in member cannot write Home content', async () => {
  await assertFails(
    memberDb().collection('siteContent').doc('home').set({ sections: [] }),
  );
});

test('group admin cannot write Home content', async () => {
  const db = testEnv
    .authenticatedContext('groupAdmin1', { email: 'ga@example.com' })
    .firestore();
  await assertFails(db.collection('siteContent').doc('home').set({ sections: [] }));
});

test('admin can write Home content', async () => {
  await assertSucceeds(
    adminDb().collection('siteContent').doc('home').set({ sections: [] }),
  );
});

