// Parses every SKILL.md's frontmatter with `yaml`, the parser the `skills`
// installer uses, so a skill that would be skipped on install fails here first.
// With --staged it checks only the SKILL.md files staged for commit, read from
// the index, so the pre-commit hook judges exactly what gets committed.
import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import { join, relative } from "node:path";
import { fileURLToPath } from "node:url";
import { parseDocument } from "yaml";

const root = fileURLToPath(new URL("..", import.meta.url));

function* skillFiles(dir) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) yield* skillFiles(path);
    else if (entry.name === "SKILL.md") yield path;
  }
}

function* stagedSkills() {
  const git = (...args) => execFileSync("git", args, { cwd: root, encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });
  const paths = git("diff", "--cached", "--name-only", "-z", "--diff-filter=ACMR").split("\0");
  for (const where of paths) {
    if (where === "SKILL.md" || where.endsWith("/SKILL.md")) yield [where, git("show", `:0:${where}`)];
  }
}

function* workingTreeSkills() {
  for (const file of skillFiles(join(root, "skills"))) {
    yield [relative(root, file), readFileSync(file, "utf8")];
  }
}

const failures = [];

for (const [where, text] of process.argv.includes("--staged") ? stagedSkills() : workingTreeSkills()) {
  const match = text.match(/^---\r?\n([\s\S]*?)\r?\n---/);
  if (!match) {
    failures.push(`${where}: no frontmatter block`);
    continue;
  }
  const doc = parseDocument(match[1], { strict: true, uniqueKeys: true });
  if (doc.errors.length > 0) {
    failures.push(`${where}: ${doc.errors[0].message.split("\n")[0]}`);
    continue;
  }
  const data = doc.toJS();
  for (const key of ["name", "description"]) {
    if (typeof data?.[key] !== "string" || data[key].trim() === "") {
      failures.push(`${where}: missing \`${key}\``);
    }
  }
}

if (failures.length > 0) {
  console.error(failures.join("\n"));
  console.error(
    `\n${failures.length} SKILL.md frontmatter error(s). Quote any value containing ": " or starting with a YAML indicator character.`,
  );
  process.exit(1);
}
console.log("All SKILL.md frontmatter parses.");
