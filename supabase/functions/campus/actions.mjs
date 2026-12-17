import {stageDirectFile,directFileAccess,directFileDelivery} from './direct_files.mjs';
import {stageProjectFile,projectFileDelivery} from './project_files.mjs';
import {mentorshipContact, mentorshipSummary, mentorshipWorkspace, listMentors, requestMentorship, respondMentorship, setMentorshipAvailability} from './mentorship.mjs';
import {beginAcademicUpload,validateAcademicUpload,academicDelivery,academicFileAccess,resourceLibrary} from './academic_files.mjs';
import { updateCommunity, communityStatus, decideMembership, communityInviteCandidates, communityGovernance, suggestCommunity, reviewSuggestion } from './community_governance.mjs';
import {personalProfile,saveProfile,reviewDetail,readIdentityFile,saveIdentityFile,requestAccountReview,graduationQueue,reviewGraduation} from './account_management.mjs';
import {submitDraft, resolveDraft} from './draft_submissions.mjs';
import {
  addComment,
  createCommunity,
  editComment,
  editPost,
  moderatePost,
  publishPost,
  reportPost,

  setCommunityMembership,
  setPostReaction,
} from './accounts_communities_mentorship.mjs';
import { saveAnnouncement } from './administration.mjs';
import { getHomeOverview } from './home.mjs';
import { proposeMentorshipSession, respondMentorshipSession } from './mentorship_sessions.mjs';
import {
  directUnread,directHistory,listDirectConversations,directTyping,deleteDirectMessage,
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
  listProjects, projectDetail, projectApplications, projectWorkspace, projectLifecycle, applyToProject,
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
  stageDirectFile,directFileAccess,directFileDelivery,stageProjectFile,projectFileDelivery,beginAcademicUpload,validateAcademicUpload,academicDelivery,academicFileAccess,resourceLibrary,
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
  mentorshipContact, mentorshipSummary, mentorshipWorkspace, listMentors,
  setMentorshipAvailability,
  requestMentorship,
  respondMentorship,
  setMemberStatus,
  saveAnnouncement,
  getHomeOverview,
  proposeMentorshipSession,
  respondMentorshipSession,
  directUnread,directHistory,listDirectConversations,directTyping,deleteDirectMessage,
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
  listProjects, projectDetail, projectApplications, projectWorkspace, projectLifecycle, applyToProject,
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
