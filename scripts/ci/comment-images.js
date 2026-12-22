const loadImages = require('./comment-images/images');
const renderComment = require('./comment-images/render');
const publishComment = require('./comment-images/publish');

module.exports = async ({ github, context, core }) => {
  const images = await loadImages({ github, context });
  const body = renderComment(images, context);
  await publishComment({ github, context, core, body });
};
