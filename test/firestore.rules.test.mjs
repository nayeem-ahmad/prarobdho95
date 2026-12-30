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
    await db.collection('users').doc('pending1').set({
      email: 'pending@example.com',
      role: 'member',
      displayName: 'Pending One',
      approvalStatus: 'pending',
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

function groupAdminDb() {
  return testEnv
    .authenticatedContext('groupAdmin1', { email: 'ga@example.com' })
    .firestore();
}

function pendingDb() {
  return testEnv
    .authenticatedContext('pending1', { email: 'pending@example.com' })
    .firestore();
}

function tomorrow() {
  return new Date(Date.now() + 24 * 60 * 60 * 1000);
}

test('signed-in member can list all users for the directory', async () => {
  await assertSucceeds(memberDb().collection('users').get());
});

test('signed-in member can read another member profile', async () => {
  await assertSucceeds(memberDb().collection('users').doc('member2').get());
});

test('signed-in member can update own profile fields', async () => {
  await assertSucceeds(
    memberDb().collection('users').doc('member1').update({
      displayName: 'Member One Updated',
    }),
  );
});

test('signed-in member cannot update another member profile', async () => {
  await assertFails(
    memberDb().collection('users').doc('member2').update({ displayName: 'Hacked' }),
  );
});

test('group admin cannot update another member profile', async () => {
  await assertFails(
    groupAdminDb().collection('users').doc('member2').update({
      displayName: 'Hacked by group admin',
    }),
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

function samplePost(authorUid, createdAt = new Date()) {
  return {
    authorUid,
    authorName: 'Author',
    text: 'Hello alumni',
    createdAt,
    likedBy: [],
    commentsCount: 0,
    taggedMembers: [],
  };
}

function samplePoll(overrides = {}) {
  return {
    allowMultiple: false,
    allowAddOptions: true,
    closed: false,
    closesAt: null,
    options: [
      { id: 'a', text: 'Friday', createdByUid: 'admin1', voterUids: [] },
      { id: 'b', text: 'Saturday', createdByUid: 'admin1', voterUids: [] },
    ],
    ...overrides,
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

test('member can create a post when membersCanPost is true', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').set({
      membersCanPost: true,
    });
  });
  await assertSucceeds(
    memberDb().collection('posts').add(samplePost('member1')),
  );
});

test('group admin can create a post when membersCanPost is false', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').set({
      membersCanPost: false,
    });
  });
  await assertSucceeds(
    groupAdminDb().collection('posts').add(samplePost('groupAdmin1')),
  );
});

function sampleCall(callerId, calleeId) {
  return {
    callerId,
    calleeId,
    status: 'ringing',
    mode: 'voice',
  };
}

test('member can create a call when settings doc is missing', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').delete();
  });
  await assertSucceeds(
    memberDb().collection('calls').add(sampleCall('member1', 'member2')),
  );
});

test('member cannot create a call when callingEnabled is false', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').set({
      callingEnabled: false,
    });
  });
  await assertFails(
    memberDb().collection('calls').add(sampleCall('member1', 'member2')),
  );
});

test('member can create a call when app calling is off and web calling is on', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').set({
      callingEnabled: false,
      callingEnabledOnWeb: true,
    });
  });
  await assertSucceeds(
    memberDb().collection('calls').add(sampleCall('member1', 'member2')),
  );
});

test('member cannot create a call when app and web calling are both off', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').set({
      callingEnabled: false,
      callingEnabledOnWeb: false,
    });
  });
  await assertFails(
    memberDb().collection('calls').add(sampleCall('member1', 'member2')),
  );
});

test('approved member can write own presence and list presence', async () => {
  await assertSucceeds(
    memberDb().collection('presence').doc('member1').set({
      lastSeen: new Date(),
    }),
  );
  await assertSucceeds(memberDb().collection('presence').get());
  await assertSucceeds(
    memberDb().collection('presence').doc('member1').delete(),
  );
});

test('member cannot write another member presence', async () => {
  await assertFails(
    memberDb().collection('presence').doc('member2').set({
      lastSeen: new Date(),
    }),
  );
});

test('pending member cannot write presence', async () => {
  await assertFails(
    pendingDb().collection('presence').doc('pending1').set({
      lastSeen: new Date(),
    }),
  );
});

test('admin can create their own post', async () => {
  await assertSucceeds(adminDb().collection('posts').add(samplePost('admin1')));
});

test('group admin can create their own post', async () => {
  await assertSucceeds(groupAdminDb().collection('posts').add(samplePost('groupAdmin1')));
});

test('member cannot read a future post', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('future-read').set(
      samplePost('admin1', tomorrow()),
    );
  });
  await assertFails(memberDb().collection('posts').doc('future-read').get());
  await assertSucceeds(adminDb().collection('posts').doc('future-read').get());
});

test('member can list live posts with createdAt filter', async () => {
  await assertSucceeds(
    memberDb()
      .collection('posts')
      .where('createdAt', '<=', new Date())
      .orderBy('createdAt', 'desc')
      .get(),
  );
});

test('member cannot list all posts without createdAt filter', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('future-list').set(
      samplePost('admin1', tomorrow()),
    );
  });
  await assertFails(memberDb().collection('posts').get());
  await assertFails(
    memberDb().collection('posts').orderBy('createdAt', 'desc').get(),
  );
});

test('author cannot change createdAt', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('ga-post').set(
      samplePost('groupAdmin1'),
    );
  });
  await assertFails(
    groupAdminDb().collection('posts').doc('ga-post').update({
      createdAt: new Date(Date.now() - 24 * 60 * 60 * 1000),
    }),
  );
  await assertSucceeds(
    groupAdminDb().collection('posts').doc('ga-post').update({ text: 'Edited' }),
  );
});

test('group admin cannot create a future post', async () => {
  await assertFails(
    groupAdminDb().collection('posts').add(samplePost('groupAdmin1', tomorrow())),
  );
});

test('admin can create a future post and update createdAt', async () => {
  const ref = await assertSucceeds(
    adminDb().collection('posts').add(samplePost('admin1', tomorrow())),
  );
  await assertSucceeds(
    adminDb().collection('posts').doc(ref.id).update({
      createdAt: new Date(Date.now() + 2 * 24 * 60 * 60 * 1000),
    }),
  );
});

test('member cannot read a post moved into the future', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('will-hide').set(
      samplePost('admin1'),
    );
  });
  await assertSucceeds(memberDb().collection('posts').doc('will-hide').get());
  await assertSucceeds(
    adminDb().collection('posts').doc('will-hide').update({
      createdAt: tomorrow(),
    }),
  );
  await assertFails(memberDb().collection('posts').doc('will-hide').get());
});

test('member cannot read comments on a future post', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('posts').doc('future-comments').set(
      samplePost('admin1', tomorrow()),
    );
    await db
      .collection('posts')
      .doc('future-comments')
      .collection('comments')
      .doc('c1')
      .set({
        authorUid: 'admin1',
        authorName: 'Admin',
        text: 'Secret',
        createdAt: new Date(),
      });
  });
  await assertFails(
    memberDb()
      .collection('posts')
      .doc('future-comments')
      .collection('comments')
      .get(),
  );
  await assertFails(
    memberDb()
      .collection('posts')
      .doc('future-comments')
      .collection('comments')
      .doc('c1')
      .get(),
  );
  await assertSucceeds(
    adminDb()
      .collection('posts')
      .doc('future-comments')
      .collection('comments')
      .doc('c1')
      .get(),
  );
});

test('member cannot like a future post', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('future-like').set(
      samplePost('admin1', tomorrow()),
    );
  });
  await assertFails(
    memberDb().collection('posts').doc('future-like').update({
      likedBy: ['member1'],
    }),
  );
  await assertSucceeds(
    adminDb().collection('posts').doc('future-like').update({
      likedBy: ['admin1'],
    }),
  );
});

function sampleActivity(type, linkedMemberUid, extra = {}) {
  return {
    authorUid: 'system',
    authorName: 'Prarobdho 95',
    text: 'Welcome A member to Prarobdho 95!',
    createdAt: new Date(),
    likedBy: [],
    commentsCount: 0,
    taggedMembers: [],
    postType: 'member_activity',
    activityType: type,
    linkedMemberUid,
    hidden: false,
    ...extra,
  };
}

test('member cannot create a photo activity card at a random id', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').delete();
  });
  await assertFails(
    memberDb()
      .collection('posts')
      .doc('flood_photo_1')
      .set(sampleActivity('photo', 'member1')),
  );
});

test('admin cannot create a joined activity card at a random id', async () => {
  await assertFails(
    adminDb()
      .collection('posts')
      .doc('flood_joined_1')
      .set(sampleActivity('joined', 'member2')),
  );
});

test('member can create a photo activity card for self', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').delete();
  });
  await assertSucceeds(
    memberDb()
      .collection('posts')
      .doc('activity_photo_member1')
      .set(sampleActivity('photo', 'member1')),
  );
});

test('member cannot create a joined activity card', async () => {
  await assertFails(
    memberDb()
      .collection('posts')
      .doc('activity_joined_member1')
      .set(sampleActivity('joined', 'member1')),
  );
});

test('member cannot create a photo activity card for another member', async () => {
  await assertFails(
    memberDb()
      .collection('posts')
      .doc('activity_photo_member2')
      .set(sampleActivity('photo', 'member2')),
  );
});

test('member cannot create an activity card as themselves', async () => {
  await assertFails(
    memberDb()
      .collection('posts')
      .doc('activity_photo_self_author')
      .set(sampleActivity('photo', 'member1', { authorUid: 'member1' })),
  );
});

test('admin can create a joined activity card', async () => {
  await assertSucceeds(
    adminDb()
      .collection('posts')
      .doc('activity_joined_member2')
      .set(sampleActivity('joined', 'member2')),
  );
});

test('member cannot create activity when master toggle is off', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').set({
      feedActivityEnabled: false,
    });
  });
  await assertFails(
    memberDb()
      .collection('posts')
      .doc('activity_photo_off')
      .set(sampleActivity('photo', 'member1')),
  );
});

test('admin can delete an activity card; member cannot', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('activity_del').set(
      sampleActivity('joined', 'member1'),
    );
  });
  await assertFails(memberDb().collection('posts').doc('activity_del').delete());
  await assertSucceeds(adminDb().collection('posts').doc('activity_del').delete());
});

test('member can increment commentsCount on a live activity post', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('activity_cmt').set(
      sampleActivity('joined', 'member1'),
    );
  });
  await assertSucceeds(
    memberDb().collection('posts').doc('activity_cmt').update({
      commentsCount: 1,
    }),
  );
});

test('member cannot overwrite an existing photo activity card', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('activity_photo_dup').set(
      sampleActivity('photo', 'member1'),
    );
    await ctx.firestore().collection('siteContent').doc('settings').delete();
  });
  await assertFails(
    memberDb()
      .collection('posts')
      .doc('activity_photo_dup')
      .set(sampleActivity('photo', 'member1', { text: 'Nayeem added a profile photo.' })),
  );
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

test('pending user cannot list the directory', async () => {
  await assertFails(pendingDb().collection('users').get());
});

test('pending user can read own profile and not another member', async () => {
  await assertSucceeds(pendingDb().collection('users').doc('pending1').get());
  await assertFails(pendingDb().collection('users').doc('member2').get());
});

test('pending user cannot read Home content', async () => {
  await assertFails(pendingDb().collection('siteContent').doc('home').get());
});

test('pending user cannot self-approve', async () => {
  await assertFails(
    pendingDb().collection('users').doc('pending1').update({
      approvalStatus: 'approved',
    }),
  );
});

test('pending user can submit profile fields', async () => {
  await assertSucceeds(
    pendingDb().collection('users').doc('pending1').update({
      studentId: '95301023',
      displayName: 'Pending One',
      department: 'CSE',
      profileSubmitted: true,
    }),
  );
});

test('member can vote on a live poll', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('poll-vote').set({
      ...samplePost('admin1'),
      poll: samplePoll(),
    });
  });
  await assertSucceeds(
    memberDb().collection('posts').doc('poll-vote').update({
      poll: samplePoll({
        options: [
          { id: 'a', text: 'Friday', createdByUid: 'admin1', voterUids: ['member1'] },
          { id: 'b', text: 'Saturday', createdByUid: 'admin1', voterUids: [] },
        ],
      }),
    }),
  );
});

test('member can add an option when the poll allows it', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('poll-add').set({
      ...samplePost('admin1'),
      poll: samplePoll(),
    });
  });
  await assertSucceeds(
    memberDb().collection('posts').doc('poll-add').update({
      poll: samplePoll({
        options: [
          { id: 'a', text: 'Friday', createdByUid: 'admin1', voterUids: [] },
          { id: 'b', text: 'Saturday', createdByUid: 'admin1', voterUids: [] },
          { id: 'c', text: 'Sunday', createdByUid: 'member1', voterUids: [] },
        ],
      }),
    }),
  );
});

test('member cannot add an option when the poll forbids it', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('poll-no-add').set({
      ...samplePost('admin1'),
      poll: samplePoll({ allowAddOptions: false }),
    });
  });
  await assertFails(
    memberDb().collection('posts').doc('poll-no-add').update({
      poll: samplePoll({
        allowAddOptions: false,
        options: [
          { id: 'a', text: 'Friday', createdByUid: 'admin1', voterUids: [] },
          { id: 'b', text: 'Saturday', createdByUid: 'admin1', voterUids: [] },
          { id: 'c', text: 'Sunday', createdByUid: 'member1', voterUids: [] },
        ],
      }),
    }),
  );
});

test('member cannot close a poll or change its settings', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('poll-lock').set({
      ...samplePost('admin1'),
      poll: samplePoll(),
    });
  });
  await assertFails(
    memberDb().collection('posts').doc('poll-lock').update({
      poll: samplePoll({ closed: true }),
    }),
  );
  await assertFails(
    memberDb().collection('posts').doc('poll-lock').update({
      poll: samplePoll({ allowMultiple: true }),
    }),
  );
});

test('member cannot vote on a closed or scheduled poll', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('posts').doc('poll-closed').set({
      ...samplePost('admin1'),
      poll: samplePoll({ closed: true }),
    });
    await db.collection('posts').doc('poll-future').set({
      ...samplePost('admin1', tomorrow()),
      poll: samplePoll(),
    });
  });
  await assertFails(
    memberDb().collection('posts').doc('poll-closed').update({
      poll: samplePoll({
        closed: true,
        options: [
          { id: 'a', text: 'Friday', createdByUid: 'admin1', voterUids: ['member1'] },
          { id: 'b', text: 'Saturday', createdByUid: 'admin1', voterUids: [] },
        ],
      }),
    }),
  );
  await assertFails(
    memberDb().collection('posts').doc('poll-future').update({
      poll: samplePoll({
        options: [
          { id: 'a', text: 'Friday', createdByUid: 'admin1', voterUids: ['member1'] },
          { id: 'b', text: 'Saturday', createdByUid: 'admin1', voterUids: [] },
        ],
      }),
    }),
  );
});

test('author can close their poll', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('poll-author').set({
      ...samplePost('groupAdmin1'),
      poll: samplePoll(),
    });
  });
  await assertSucceeds(
    groupAdminDb().collection('posts').doc('poll-author').update({
      poll: samplePoll({ closed: true }),
    }),
  );
});

test('pending user cannot vote on a poll', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('posts').doc('poll-pending').set({
      ...samplePost('admin1'),
      poll: samplePoll(),
    });
  });
  await assertFails(
    pendingDb().collection('posts').doc('poll-pending').update({
      poll: samplePoll({
        options: [
          { id: 'a', text: 'Friday', createdByUid: 'admin1', voterUids: ['pending1'] },
          { id: 'b', text: 'Saturday', createdByUid: 'admin1', voterUids: [] },
        ],
      }),
    }),
  );
});

test('pending user can create a join request', async () => {
  await assertSucceeds(
    pendingDb().collection('joinRequests').doc('pending1').set({
      email: 'pending@example.com',
      displayName: 'Pending One',
      studentId: '95301023',
      department: 'CSE',
      status: 'pending',
    }),
  );
});

test('member cannot list join requests', async () => {
  await assertFails(memberDb().collection('joinRequests').get());
});

test('admin can list join requests', async () => {
  await assertSucceeds(adminDb().collection('joinRequests').get());
});

test('new user cannot create an approved profile', async () => {
  const db = testEnv
    .authenticatedContext('newbie', { email: 'new@example.com' })
    .firestore();
  await assertFails(
    db.collection('users').doc('newbie').set({
      email: 'new@example.com',
      role: 'member',
      approvalStatus: 'approved',
    }),
  );
  await assertSucceeds(
    db.collection('users').doc('newbie').set({
      email: 'new@example.com',
      role: 'member',
      approvalStatus: 'pending',
    }),
  );
});

function sampleSuggestion(authorUid, extra = {}) {
  return {
    authorUid,
    authorName: 'Member',
    text: 'Hold a reunion in Dhaka',
    type: 'improvement',
    createdAt: new Date(),
    upvotedBy: [],
    status: 'open',
    ...extra,
  };
}

function member2Db() {
  return testEnv
    .authenticatedContext('member2', { email: 'other@example.com' })
    .firestore();
}

test('member must set a valid feedback type on create', async () => {
  const missingType = sampleSuggestion('member1');
  delete missingType.type;
  await assertFails(memberDb().collection('suggestions').add(missingType));
  await assertFails(
    memberDb().collection('suggestions').add(
      sampleSuggestion('member1', { type: 'idea' }),
    ),
  );
  await assertSucceeds(
    memberDb().collection('suggestions').add(
      sampleSuggestion('member1', { type: 'bugFix' }),
    ),
  );
});

test('approved member can create and read suggestions', async () => {
  const ref = await assertSucceeds(
    memberDb().collection('suggestions').add(sampleSuggestion('member1')),
  );
  await assertSucceeds(member2Db().collection('suggestions').doc(ref.id).get());
  await assertSucceeds(memberDb().collection('suggestions').get());
});

test('approved member can create suggestion with description', async () => {
  await assertSucceeds(
    memberDb().collection('suggestions').add(
      sampleSuggestion('member1', { description: 'Need it before reunion' }),
    ),
  );
});

test('description over 4000 is rejected', async () => {
  await assertFails(
    memberDb().collection('suggestions').add(
      sampleSuggestion('member1', { description: 'a'.repeat(4001) }),
    ),
  );
});

test('pending and signed-out users cannot read or create suggestions', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('suggestions').doc('pub').set(
      sampleSuggestion('member1'),
    );
  });
  await assertFails(pendingDb().collection('suggestions').get());
  await assertFails(pendingDb().collection('suggestions').doc('pub').get());
  await assertFails(
    pendingDb().collection('suggestions').add(sampleSuggestion('pending1')),
  );
  await assertFails(
    testEnv.unauthenticatedContext().firestore().collection('suggestions').get(),
  );
});

test('member can upvote only their own uid and cannot mark done', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('suggestions').doc('vote1').set(
      sampleSuggestion('member1'),
    );
  });
  const db = member2Db();
  const batch = db.batch();
  batch.update(db.collection('suggestions').doc('vote1'), {
    upvotedBy: ['member2'],
  });
  batch.update(db.collection('users').doc('member2'), {
    feedbackUpvoteIds: ['vote1'],
  });
  await assertSucceeds(batch.commit());
  await assertFails(
    member2Db().collection('suggestions').doc('vote1').update({
      status: 'done',
    }),
  );
});

test('member cannot upvote without writing feedbackUpvoteIds', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('suggestions').doc('vote-no-ids').set(
      sampleSuggestion('member1'),
    );
  });
  await assertFails(
    member2Db().collection('suggestions').doc('vote-no-ids').update({
      upvotedBy: ['member2'],
    }),
  );
});

test('member cannot add a fourth open upvote when the limit is 3', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('suggestions').doc('v1').set(
      sampleSuggestion('member1', { upvotedBy: ['member2'] }),
    );
    await db.collection('suggestions').doc('v2').set(
      sampleSuggestion('member1', { upvotedBy: ['member2'] }),
    );
    await db.collection('suggestions').doc('v3').set(
      sampleSuggestion('member1', { upvotedBy: ['member2'] }),
    );
    await db.collection('suggestions').doc('v4').set(
      sampleSuggestion('member1'),
    );
    await db.collection('users').doc('member2').update({
      feedbackUpvoteIds: ['v1', 'v2', 'v3'],
    });
  });
  const db = member2Db();
  const batch = db.batch();
  batch.update(db.collection('suggestions').doc('v4'), {
    upvotedBy: ['member2'],
  });
  batch.update(db.collection('users').doc('member2'), {
    feedbackUpvoteIds: ['v1', 'v2', 'v3', 'v4'],
  });
  await assertFails(batch.commit());
});

test('member can unvote when already over the cap', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('suggestions').doc('over1').set(
      sampleSuggestion('member1', { upvotedBy: ['member2'] }),
    );
    await db.collection('suggestions').doc('over2').set(
      sampleSuggestion('member1', { upvotedBy: ['member2'] }),
    );
    await db.collection('suggestions').doc('over3').set(
      sampleSuggestion('member1', { upvotedBy: ['member2'] }),
    );
    await db.collection('suggestions').doc('over4').set(
      sampleSuggestion('member1', { upvotedBy: ['member2'] }),
    );
    await db.collection('users').doc('member2').update({
      feedbackUpvoteIds: ['over1', 'over2', 'over3', 'over4'],
    });
  });
  const db = member2Db();
  const batch = db.batch();
  batch.update(db.collection('suggestions').doc('over4'), {
    upvotedBy: [],
  });
  batch.update(db.collection('users').doc('member2'), {
    feedbackUpvoteIds: ['over1', 'over2', 'over3'],
  });
  await assertSucceeds(batch.commit());
});

test('member cannot add someone else to upvotedBy', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('suggestions').doc('vote-other').set(
      sampleSuggestion('member1'),
    );
  });
  const db = member2Db();
  const batch = db.batch();
  batch.update(db.collection('suggestions').doc('vote-other'), {
    upvotedBy: ['member1'],
  });
  batch.update(db.collection('users').doc('member2'), {
    feedbackUpvoteIds: ['vote-other'],
  });
  await assertFails(batch.commit());
});

test('member cannot add an upvote on a done item', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('suggestions').doc('vote-done').set(
      sampleSuggestion('member1', { status: 'done' }),
    );
  });
  const db = member2Db();
  const batch = db.batch();
  batch.update(db.collection('suggestions').doc('vote-done'), {
    upvotedBy: ['member2'],
  });
  batch.update(db.collection('users').doc('member2'), {
    feedbackUpvoteIds: ['vote-done'],
  });
  await assertFails(batch.commit());
});

test('first upvote succeeds when settings doc is missing', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').delete();
    await ctx.firestore().collection('suggestions').doc('vote-missing').set(
      sampleSuggestion('member1'),
    );
  });
  const db = member2Db();
  const batch = db.batch();
  batch.update(db.collection('suggestions').doc('vote-missing'), {
    upvotedBy: ['member2'],
  });
  batch.update(db.collection('users').doc('member2'), {
    feedbackUpvoteIds: ['vote-missing'],
  });
  await assertSucceeds(batch.commit());
});

test('admin can mark a suggestion done; group admin cannot', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('suggestions').doc('done1').set(
      sampleSuggestion('member1'),
    );
    await ctx.firestore().collection('suggestions').doc('done2').set(
      sampleSuggestion('member1'),
    );
  });
  await assertSucceeds(
    adminDb().collection('suggestions').doc('done1').update({
      status: 'done',
      resolvedByUid: 'admin1',
      resolvedByName: 'Admin',
    }),
  );
  await assertFails(
    groupAdminDb().collection('suggestions').doc('done2').update({
      status: 'done',
    }),
  );
});

test('admin can comment; members and group admins cannot', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('suggestions').doc('cmt').set(
      sampleSuggestion('member1'),
    );
  });
  await assertFails(
    memberDb().collection('suggestions').doc('cmt').collection('comments').add({
      authorUid: 'member1',
      authorName: 'Member',
      text: 'I agree',
      createdAt: new Date(),
    }),
  );
  await assertFails(
    groupAdminDb()
      .collection('suggestions')
      .doc('cmt')
      .collection('comments')
      .add({
        authorUid: 'groupAdmin1',
        authorName: 'Group Admin',
        text: 'Noted',
        createdAt: new Date(),
      }),
  );
  await assertSucceeds(
    adminDb()
      .collection('suggestions')
      .doc('cmt')
      .collection('comments')
      .add({
        authorUid: 'admin1',
        authorName: 'Admin',
        text: "We'll look at venues.",
        createdAt: new Date(),
      }),
  );
  await assertSucceeds(
    member2Db().collection('suggestions').doc('cmt').collection('comments').get(),
  );
});

test('author can delete an open suggestion but not a done one', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('suggestions').doc('open-own').set(
      sampleSuggestion('member1'),
    );
    await db.collection('suggestions').doc('done-own').set(
      sampleSuggestion('member1', { status: 'done' }),
    );
    await db.collection('suggestions').doc('open-other').set(
      sampleSuggestion('member2'),
    );
  });
  await assertSucceeds(memberDb().collection('suggestions').doc('open-own').delete());
  await assertFails(memberDb().collection('suggestions').doc('done-own').delete());
  await assertFails(memberDb().collection('suggestions').doc('open-other').delete());
  await assertSucceeds(adminDb().collection('suggestions').doc('done-own').delete());
});

function sampleBatch() {
  return {
    type: 'batch',
    title: 'Prarobdho 95',
    lastText: '',
    lastSenderName: '',
    mutedBy: [],
    lastReadAtBy: {},
  };
}

function sampleDm(a, b) {
  const memberIds = [a, b].sort();
  return {
    type: 'dm',
    memberIds,
    lastText: '',
    lastSenderName: '',
    mutedBy: [],
    lastReadAtBy: {},
  };
}

function sampleChatMessage(senderId, text = 'hello') {
  return {
    senderId,
    senderName: 'Member',
    text,
    createdAt: new Date(),
  };
}

test('approved member can create and read the batch conversation', async () => {
  await assertSucceeds(
    memberDb().collection('conversations').doc('batch').set(sampleBatch()),
  );
  await assertSucceeds(memberDb().collection('conversations').doc('batch').get());
});

test('pending member cannot read the batch conversation', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('conversations').doc('batch').set(sampleBatch());
  });
  await assertFails(pendingDb().collection('conversations').doc('batch').get());
});

test('dm is readable only by its two members', async () => {
  await assertSucceeds(
    memberDb().collection('conversations').doc('member1_member2').set(
      sampleDm('member1', 'member2'),
    ),
  );
  await assertSucceeds(
    member2Db().collection('conversations').doc('member1_member2').get(),
  );
  await assertFails(
    groupAdminDb().collection('conversations').doc('member1_member2').get(),
  );
});

test('member cannot create a DM that omits themselves', async () => {
  await assertFails(
    memberDb().collection('conversations').doc('member2_groupAdmin1').set(
      sampleDm('member2', 'groupAdmin1'),
    ),
  );
});

test('member can get a missing DM they would belong to, then create it', async () => {
  const ref = memberDb().collection('conversations').doc('member1_newfriend');
  await assertSucceeds(ref.get());
  await assertSucceeds(ref.set(sampleDm('member1', 'newfriend')));
});

test('member cannot get a missing DM they would not belong to', async () => {
  await assertFails(
    memberDb().collection('conversations').doc('outsider1_outsider2').get(),
  );
});

test('approved member can send a batch message; pending cannot', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('conversations').doc('batch').set(sampleBatch());
  });
  await assertSucceeds(
    memberDb().collection('conversations').doc('batch').collection('messages').add(
      sampleChatMessage('member1'),
    ),
  );
  await assertFails(
    pendingDb().collection('conversations').doc('batch').collection('messages').add(
      sampleChatMessage('pending1'),
    ),
  );
});

test('sender and admin can delete a batch message; other member and groupAdmin cannot', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('conversations').doc('batch').set(sampleBatch());
    await db.collection('conversations').doc('batch').collection('messages').doc('m1').set(
      sampleChatMessage('member1', 'mine'),
    );
  });
  await assertSucceeds(
    memberDb().collection('conversations').doc('batch').collection('messages').doc('m1').delete(),
  );
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('conversations').doc('batch').collection('messages').doc('m2').set(
      sampleChatMessage('member1', 'again'),
    );
  });
  await assertFails(
    member2Db().collection('conversations').doc('batch').collection('messages').doc('m2').delete(),
  );
  await assertFails(
    groupAdminDb().collection('conversations').doc('batch').collection('messages').doc('m2').delete(),
  );
  await assertSucceeds(
    adminDb().collection('conversations').doc('batch').collection('messages').doc('m2').delete(),
  );
});

test('member cannot create a message when messagingEnabled is false', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('siteContent').doc('settings').set({
      messagingEnabled: false,
    });
    await db.collection('conversations').doc('batch').set(sampleBatch());
  });
  await assertFails(
    memberDb().collection('conversations').doc('batch').collection('messages').add(
      sampleChatMessage('member1'),
    ),
  );
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('siteContent').doc('settings').delete();
  });
});

test('member can mute self on batch and cannot mute someone else', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('conversations').doc('batch').set(sampleBatch());
  });
  await assertSucceeds(
    memberDb().collection('conversations').doc('batch').update({
      mutedBy: ['member1'],
    }),
  );
  await assertFails(
    memberDb().collection('conversations').doc('batch').update({
      mutedBy: ['member1', 'member2'],
    }),
  );
});

function sampleFamily(extra = {}) {
  return {
    spouseName: 'Nadia',
    children: [{ name: 'Amina', gender: 'daughter', birthYear: 2014 }],
    visibleToSelf: false,
    visibleToFriends: false,
    ...extra,
  };
}

test('admin can create, read, and delete a private family record', async () => {
  await assertSucceeds(
    adminDb().collection('family').doc('member2').set(sampleFamily()),
  );
  await assertSucceeds(adminDb().collection('family').doc('member2').get());
  await assertSucceeds(adminDb().collection('family').get());
  await assertSucceeds(adminDb().collection('family').doc('member2').delete());
});

test('member and groupAdmin cannot create a family record', async () => {
  await assertFails(
    memberDb().collection('family').doc('member1').set(sampleFamily()),
  );
  await assertFails(
    groupAdminDb().collection('family').doc('member2').set(sampleFamily()),
  );
});

test('member cannot read another member family when both flags are off', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('family').doc('member2').set(sampleFamily());
  });
  await assertFails(memberDb().collection('family').doc('member2').get());
  await assertFails(member2Db().collection('family').doc('member2').get());
  await assertFails(groupAdminDb().collection('family').doc('member2').get());
  await assertFails(memberDb().collection('family').get());
});

test('owner can read and update details when visibleToSelf, and cannot flip flags', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('family').doc('member1').set(
      sampleFamily({ visibleToSelf: true }),
    );
  });
  await assertSucceeds(memberDb().collection('family').doc('member1').get());
  await assertSucceeds(
    memberDb().collection('family').doc('member1').update({
      spouseName: 'Nadia Rahman',
      children: [
        { name: 'Amina', gender: 'daughter', birthYear: 2014 },
        { name: 'Rahim', gender: 'son' },
      ],
    }),
  );
  await assertFails(
    memberDb().collection('family').doc('member1').update({
      visibleToFriends: true,
    }),
  );
  await assertFails(
    memberDb().collection('family').doc('member1').update({
      visibleToSelf: false,
    }),
  );
});

test('classmate can read when visibleToFriends and cannot write', async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('family').doc('member2').set(
      sampleFamily({ visibleToFriends: true }),
    );
  });
  await assertSucceeds(memberDb().collection('family').doc('member2').get());
  await assertFails(
    memberDb().collection('family').doc('member2').update({
      spouseName: 'Hacked',
    }),
  );
  await assertFails(pendingDb().collection('family').doc('member2').get());
});

test('family writes require short spouse name, children list, and both flags', async () => {
  await assertFails(
    adminDb().collection('family').doc('member2').set({
      spouseName: 'Nadia',
      children: [{ name: 'Amina', gender: 'daughter' }],
      visibleToSelf: false,
    }),
  );
  await assertFails(
    adminDb().collection('family').doc('member2').set({
      spouseName: 'N'.repeat(81),
      children: [{ name: 'Amina', gender: 'daughter' }],
      visibleToSelf: false,
      visibleToFriends: false,
    }),
  );
  await assertFails(
    adminDb().collection('family').doc('member2').set({
      spouseName: 'Nadia',
      children: Array.from({ length: 13 }, (_, i) => ({
        name: `Child ${i}`,
        gender: '',
      })),
      visibleToSelf: false,
      visibleToFriends: false,
    }),
  );
});

test('family allows twelve valid children', async () => {
  await assertSucceeds(
    adminDb().collection('family').doc('member2').set(sampleFamily({
      children: Array.from({ length: 12 }, (_, i) => ({
        name: `Child ${i}`,
        gender: i % 2 ? 'son' : 'daughter',
        birthYear: 2000 + i,
      })),
    })),
  );
});

test('family child maps reject bad gender and birth year', async () => {
  await assertSucceeds(adminDb().collection('family').doc('member2').set(sampleFamily()));
  await assertFails(
    adminDb().collection('family').doc('member2').set(sampleFamily({
      children: [{ name: 'Amina', gender: 'other' }],
    })),
  );
  await assertFails(
    adminDb().collection('family').doc('member2').set(sampleFamily({
      children: [{ name: 'Amina', gender: 'daughter', birthYear: 1979 }],
    })),
  );
});

function sampleGallery(overrides = {}) {
  return {
    title: 'Reunion',
    description: '',
    occasionDate: new Date('2024-01-15'),
    createdByUid: 'admin1',
    createdByName: 'Admin',
    createdAt: new Date('2024-01-01'),
    isPublished: true,
    allowContributions: true,
    contributorsCount: 0,
    mediaCount: 0,
    tags: [],
    ...overrides,
  };
}

function sampleMedia(overrides = {}) {
  return {
    galleryId: 'open',
    type: 'image',
    url: 'https://example.com/a.jpg',
    caption: 'The old cafeteria',
    overallComment: 'Reunion 2010 from my camera',
    uploadedByUid: 'member1',
    uploadedByName: 'Member One',
    uploadedAt: new Date(),
    likes: 0,
    likedBy: [],
    ...overrides,
  };
}

async function seedGalleries() {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('galleries').doc('open').set(sampleGallery());
    await db.collection('galleries').doc('closed').set(sampleGallery({
      title: 'Closed',
      allowContributions: false,
    }));
    const legacy = sampleGallery({ title: 'Legacy' });
    delete legacy.allowContributions;
    await db.collection('galleries').doc('legacy').set(legacy);
    await db.collection('galleries').doc('draft').set(sampleGallery({
      title: 'Draft',
      isPublished: false,
    }));
  });
}

test('member can upload to an open published album', async () => {
  await seedGalleries();
  await assertSucceeds(
    memberDb().collection('galleries').doc('open').collection('media').add(
      sampleMedia(),
    ),
  );
});

test('member can upload to a legacy album with no allowContributions field', async () => {
  await seedGalleries();
  await assertSucceeds(
    memberDb().collection('galleries').doc('legacy').collection('media').add(
      sampleMedia({ galleryId: 'legacy' }),
    ),
  );
});

test('member cannot upload to a published album with contributions off', async () => {
  await seedGalleries();
  await assertFails(
    memberDb().collection('galleries').doc('closed').collection('media').add(
      sampleMedia({ galleryId: 'closed' }),
    ),
  );
});

test('admin can upload to a published album with contributions off', async () => {
  await seedGalleries();
  await assertSucceeds(
    adminDb().collection('galleries').doc('closed').collection('media').add(
      sampleMedia({
        galleryId: 'closed',
        uploadedByUid: 'admin1',
        uploadedByName: 'Admin',
      }),
    ),
  );
});

test('member cannot upload to an unpublished album', async () => {
  await seedGalleries();
  await assertFails(
    memberDb().collection('galleries').doc('draft').collection('media').add(
      sampleMedia({ galleryId: 'draft' }),
    ),
  );
});

test('pending member cannot upload to an open album', async () => {
  await seedGalleries();
  await assertFails(
    pendingDb().collection('galleries').doc('open').collection('media').add(
      sampleMedia({ uploadedByUid: 'pending1' }),
    ),
  );
});

test('member can read published albums and cannot read drafts', async () => {
  await seedGalleries();
  await assertSucceeds(memberDb().collection('galleries').doc('open').get());
  await assertSucceeds(memberDb().collection('galleries').doc('closed').get());
  await assertFails(memberDb().collection('galleries').doc('draft').get());
  await assertSucceeds(adminDb().collection('galleries').doc('draft').get());
});

test('member cannot create albums; admin can', async () => {
  await assertFails(memberDb().collection('galleries').add(sampleGallery()));
  await assertSucceeds(adminDb().collection('galleries').add(sampleGallery()));
});

async function seedAlbumMedia() {
  await seedGalleries();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const media = db.collection('galleries').doc('open').collection('media');
    await media.doc('own').set(sampleMedia({ uploadedByUid: 'member1' }));
    await media.doc('other').set(sampleMedia({ uploadedByUid: 'member2' }));
  });
}

test('member can delete own album media', async () => {
  await seedAlbumMedia();
  await assertSucceeds(
    memberDb().collection('galleries').doc('open').collection('media').doc('own').delete(),
  );
});

test('member cannot delete another member album media', async () => {
  await seedAlbumMedia();
  await assertFails(
    memberDb().collection('galleries').doc('open').collection('media').doc('other').delete(),
  );
});

test('admin can delete any album media', async () => {
  await seedAlbumMedia();
  await assertSucceeds(
    adminDb().collection('galleries').doc('open').collection('media').doc('other').delete(),
  );
});

test('groupAdmin cannot delete another member album media', async () => {
  await seedAlbumMedia();
  await assertFails(
    groupAdminDb().collection('galleries').doc('open').collection('media').doc('other').delete(),
  );
});

test('pending member cannot delete own album media', async () => {
  await seedGalleries();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore()
      .collection('galleries').doc('open').collection('media').doc('pending-own')
      .set(sampleMedia({ uploadedByUid: 'pending1' }));
  });
  await assertFails(
    pendingDb().collection('galleries').doc('open').collection('media').doc('pending-own').delete(),
  );
});

