const fs = require('fs');
const path = require('path');

const specs = [
  ['bios', 'BIOS without GPT', 'alpine-bios.qcow2', 'qcow2', 'none'],
  ['bios-gpt', 'BIOS with GPT', 'alpine-bios-gpt.qcow2', 'qcow2', 'bios'],
  ['uefi', 'UEFI', 'alpine-uefi.qcow2', 'qcow2', 'uefi']
];

function findArtifact(artifacts, name) {
  const artifact = artifacts.get(name);
  if (!artifact || artifact.expired) {
    throw new Error(`Missing or expired artifact: ${name}`);
  }
  return artifact;
}

function readMetadata(suffix, name) {
  const file = path.join(
    process.env.GITHUB_WORKSPACE,
    'image-metadata',
    name,
    `${suffix}.json`
  );
  return JSON.parse(fs.readFileSync(file, 'utf8'));
}

function validateMetadata(metadata, spec) {
  const [suffix, scenario, image, format, layout] = spec;
  if (
    metadata.scenario !== scenario ||
    metadata.image !== image ||
    metadata.format !== format ||
    metadata.layout !== layout ||
    !Number.isSafeInteger(metadata.size_bytes) ||
    metadata.size_bytes <= 0 ||
    !/^[0-9a-f]{64}$/.test(metadata.sha256)
  ) {
    throw new Error(`Invalid metadata for ${image} (${suffix})`);
  }
}

module.exports = async ({ github, context }) => {
  const { owner, repo } = context.repo;
  const artifacts = await github.paginate(
    github.rest.actions.listWorkflowRunArtifacts,
    { owner, repo, run_id: context.runId, per_page: 100 }
  );
  const byName = new Map(artifacts.map(item => [item.name, item]));

  return specs.map(spec => {
    const [suffix] = spec;
    const metadataName = `alpine-vm-image-metadata-${suffix}`;
    const imageName = `alpine-vm-image-${suffix}`;
    findArtifact(byName, metadataName);
    const metadata = readMetadata(suffix, metadataName);
    validateMetadata(metadata, spec);
    const artifact = findArtifact(byName, imageName);
    return { ...metadata, suffix, artifact };
  });
};
