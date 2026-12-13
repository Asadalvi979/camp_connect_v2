import {beginAcademicUpload,validateAcademicUpload,academicDelivery,academicFileAccess,resourceLibrary} from './academic_files.mjs';
import { updateCommunity, communityStatus, decideMembership, communityInviteCandidates, communityGovernance, suggestCommunity, reviewSuggestion } from './community_governance.mjs';
import {personalProfile,saveProfile,reviewDetail,readIdentityFile,saveIdentityFile,requestAccountReview,graduationQueue,reviewGraduation} from './account_management.mjs';
import {submitDraft, resolveDraft} from './draft_submissions.mjs';
import {
  addComment,
  createCommunity,
  editComment,
  editPost,
  listMentors,
  moderatePost,
  publishPost,
  reportPost,
  requestMentorship,
  respondMentorship,

  setCommunityMembership,
  setMentorshipAvailability,
  setPostReaction,
} from './accounts_communities_mentorship.mjs';
import { saveAnnouncement } from './administration.mjs';
import { getHomeOverview } from './home.mjs';
import { proposeMentorshipSession, respondMentorshipSession } from './mentorship_sessions.mjs';
import {
  getConversationContact,
  listMessagingMembers,
  markConversationRead,
  moderateMessage,
  openConversation,
  reportMessage,
  respondMessageRequest,
  sendMessage,
  setConversationBlock,
} from './messaging.mjs';
import { markNotificationsRead } from './notifications.mjs';
import {
  applyToProject,
  leaveProjectTeam,
  moderateProject,
  reportProject,
  reviewProjectApplication,
  saveProject,
  sendProjectMessage,
} from './projects.mjs';
import {
  getRecommendations,
  saveRecommendationInterests,
  setRecommendationFeedback,
} from './recommendations.mjs';
import { registerAccount, assignReview, releaseCms, resubmitAlumni, reviewAlumni, setMemberStatus } from './registration.mjs';
import {
  getResourceAuthor,
  listSavedResources,
  moderateResource,
  removeResource,
  reportResource,
  saveResource,
  setResourceSaved,
} from './resources.mjs';

export const actions = new Map(Object.entries({
  beginAcademicUpload,validateAcademicUpload,academicDelivery,academicFileAccess,resourceLibrary,
  updateCommunity, communityStatus, decideMembership, communityInviteCandidates, communityGovernance, suggestCommunity, reviewSuggestion,
  submitDraft, resolveDraft,
  reviewAlumni,
  saveProfile, personalProfile, reviewDetail, readIdentityFile,saveIdentityFile, requestAccountReview, graduationQueue, reviewGraduation,
  resubmitAlumni,
  createCommunity,
  setCommunityMembership,
  publishPost,
  publishPhotoPost: publishPost,
  editPost,
  addComment,
  editComment,
  setPostReaction,
  reportPost,
  moderatePost,
  listMentors,
  setMentorshipAvailability,
  requestMentorship,
  respondMentorship,
  setMemberStatus,
  saveAnnouncement,
  getHomeOverview,
  proposeMentorshipSession,
  respondMentorshipSession,
  getConversationContact,
  listMessagingMembers,
  openConversation,
  respondMessageRequest,
  sendMessage,
  markConversationRead,
  setConversationBlock,
  reportMessage,
  moderateMessage,
  markNotificationsRead,
  saveProject,
  applyToProject,
  reviewProjectApplication,
  leaveProjectTeam,
  sendProjectMessage,
  reportProject,
  moderateProject,
  saveRecommendationInterests,
  setRecommendationFeedback,
  getRecommendations,
  registerAccount, assignReview, releaseCms,
  saveResource,
  removeResource,
  reportResource,
  moderateResource,
  setResourceSaved,
  listSavedResources,
  getResourceAuthor,
}));
