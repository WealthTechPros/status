// Executed from src/helpers of the pinned upstream generator by the CI workflow.
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { load } = require("js-yaml");
const { getConfig } = require("./config");
const { getConfiguredSecretReferences } = require("./workflow-secrets");
const { uptimeCiWorkflow, responseTimeCiWorkflow, setupCiWorkflow } = require("./workflows");

// Render workflows without calling the GitHub API or running template updates.
jest.mock("./github", () => ({
  getOctokit: async () => ({
    repos: { listReleases: async () => ({ data: [{ tag_name: process.env.UPPTIME_RELEASE }] }) },
  }),
}));

test("the public probes need no supplementary secrets", async () => {
  const config = await getConfig();
  expect(config.secrets).toEqual([]);
  expect(getConfiguredSecretReferences(config)).toEqual([]);
});

test.each([
  ["uptime.yml", "release", "update", uptimeCiWorkflow],
  ["response-time.yml", "release", "response-time", responseTimeCiWorkflow],
  ["wtp-upptime-setup.yml", "setup", "response-time", setupCiWorkflow],
])("%s forwards only GitHub authentication in the committed and stock workflows", async (file, committedJob, command, render) => {
  const checkedIn = readFileSync(join(process.env.STATUS_ROOT, ".github", "workflows", file), "utf8");
  for (const [text, job] of [[checkedIn, committedJob], [await render(), "release"]]) {
    const steps = load(text).jobs[job].steps.filter((step) => step.with?.command === command);
    expect(steps).toHaveLength(1);
    expect(steps[0].env).toEqual({
      GH_PAT: expect.stringMatching(/^\$\{\{ (?:steps\.app_token\.outputs\.token \|\| )?secrets\.GH_PAT \|\| github\.token \}\}$/),
      SECRETS_CONTEXT: "{}",
    });
    expect(text).not.toMatch(/tojson\s*\(\s*secrets\s*\)/i);
  }
});
