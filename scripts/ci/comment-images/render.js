function formatSize(bytes) {
  const units = ['B', 'KiB', 'MiB', 'GiB'];
  let size = bytes;
  let index = 0;
  while (size >= 1024 && index < units.length - 1) {
    size /= 1024;
    index++;
  }
  return `${size.toFixed(1)} ${units[index]}`;
}

function artifactRow(image, runUrl) {
  const url = `${runUrl}/artifacts/${image.artifact.id}`;
  return [
    `| ${image.scenario}`,
    `[${image.image}](${url})`,
    image.format,
    formatSize(image.size_bytes),
    '|'
  ].join(' | ');
}

module.exports = (images, context) => {
  const { owner, repo } = context.repo;
  const repoUrl = `${context.serverUrl}/${owner}/${repo}`;
  const runUrl = `${repoUrl}/actions/runs/${context.runId}`;
  const prSha = context.payload.pull_request.head.sha;
  const qemuUrl =
    `${repoUrl}/blob/${prSha}/README.md#testing-images-with-qemu`;
  const hashes = images.map(image =>
    `- ${image.image}: \`${image.sha256}\``
  );
  const downloads = images.map(image =>
    `gh run download ${context.runId} --repo ${owner}/${repo} ` +
    `--name alpine-vm-image-${image.suffix}`
  );

  return [
    '<!-- alpine-vm-image-artifacts -->',
    '### Verified Alpine 3.25 VM images',
    '',
    'All image builds, structural checks, and QEMU guest-agent ' +
      '`guest-ping` tests passed.',
    '',
    '| Scenario | Image artifact | Format | Size |',
    '|---|---|---:|---:|',
    ...images.map(image => artifactRow(image, runUrl)),
    '',
    '<details>',
    '<summary>SHA-256 checksums</summary>',
    '',
    ...hashes,
    '',
    '</details>',
    '',
    `QEMU boot commands: [Testing images with QEMU](${qemuUrl}).`,
    'Each image was booted under QEMU and answered `guest-ping`.',
    '',
    'Download with GitHub CLI:',
    '',
    '```sh',
    ...downloads,
    '```',
    '',
    `Artifacts expire after seven days. [Workflow run](${runUrl}).`,
    `Tested merge commit: [${process.env.TESTED_SHA.slice(0, 12)}]` +
      `(${repoUrl}/commit/${process.env.TESTED_SHA}) · ` +
      `PR head: [${prSha.slice(0, 12)}](${repoUrl}/commit/${prSha})`
  ].join('\n');
};
