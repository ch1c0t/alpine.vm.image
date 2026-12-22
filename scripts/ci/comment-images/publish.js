const marker = '<!-- alpine-vm-image-artifacts -->';

module.exports = async ({ github, context, core, body }) => {
  const { owner, repo } = context.repo;
  const issue_number = context.issue.number;
  const comments = await github.paginate(
    github.rest.issues.listComments,
    { owner, repo, issue_number, per_page: 100 }
  );
  const existing = comments.find(comment =>
    comment.user?.login === 'github-actions[bot]' &&
    comment.body?.includes(marker)
  );

  if (existing) {
    await github.rest.issues.updateComment({
      owner, repo, comment_id: existing.id, body
    });
    core.info(`Updated PR comment ${existing.id}`);
    return;
  }

  await github.rest.issues.createComment({
    owner, repo, issue_number, body
  });
  core.info('Created PR image artifact comment');
};
