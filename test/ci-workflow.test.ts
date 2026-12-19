import { readFile } from "node:fs/promises";
import { describe, expect, it } from "vitest";
import { parse } from "yaml";

describe("CI workflow", () => {
  it("materializes the local contributors-please dependency before npm ci", async () => {
    const workflow = parse(
      await readFile(".github/workflows/ci.yml", "utf8")
    ) as {
      jobs: {
        check: {
          steps: Array<{
            name?: string;
            uses?: string;
            run?: string;
            with?: Record<string, string | number>;
          }>;
        };
      };
    };

    const steps = workflow.jobs.check.steps;
    const dependencyCheckoutStep = steps.find(
      step =>
        step.uses === "actions/checkout@v6" &&
        step.with?.repository === "smorinlabs/contributors-please"
    );
    const setupJust = steps.findIndex(
      step => step.uses?.startsWith("extractions/setup-just@")
    );
    const dependencySetup = steps.findIndex(
      step => step.run === "just setup-engine-dep"
    );
    const npmCi = steps.findIndex(step => step.run === "npm ci");
    const localSync = steps.findIndex(step => step.run === "just check-sync");
    const build = steps.findIndex(step => step.run === "just build");

    expect(dependencyCheckoutStep).toBeUndefined();
    expect(setupJust).toBeGreaterThanOrEqual(0);
    expect(dependencySetup).toBeGreaterThan(setupJust);
    expect(JSON.stringify(workflow)).not.toContain(
      "CONTRIBUTORS_PLEASE_LIBRARY_REF || 'main'"
    );
    expect(npmCi).toBeGreaterThan(dependencySetup);
    expect(localSync).toBeGreaterThan(npmCi);
    expect(build).toBeGreaterThan(localSync);
  });
});
