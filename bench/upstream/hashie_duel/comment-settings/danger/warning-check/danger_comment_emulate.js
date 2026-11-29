// Runs the "Post or update PR comment" script of danger-pr-comment's danger-comment.yml (extracted to SCRIPT) against a
// Danger report, with GitHub's API replaced by stubs, and prints which comment call it makes.
// Usage: node danger_comment_emulate.js SCRIPT REPORT COMMENT_EMPTY EXISTING(yes|no)
const fs = require('fs');
const [scriptPath, reportPath, commentEmpty, existing] = process.argv.slice(2);
const report = JSON.parse(fs.readFileSync(reportPath, 'utf8'));
process.env.REPORT_PATH = reportPath;
process.env.COMMENT_MARKER = '<!-- danger-report -->';
process.env.COMMENT_TITLE = 'Danger Report';
process.env.COMMENT_EMPTY = commentEmpty;
process.env.BASE_BRANCH = 'master';
const run = { id: 1, head_sha: 'a'.repeat(40), head_branch: 'topic', created_at: '2026-11-29T00:00:10Z',
  head_repository: { id: 2, owner: { login: 'contributor' } } };
const pr = { number: report.pr_number, state: 'open', created_at: '2026-11-29T00:00:00Z',
  head: { sha: run.head_sha, ref: 'topic', repo: { id: 2 } }, base: { ref: 'master', repo: { id: 1 } } };
const calls = [];
const rest = {
  pulls: { list: 'pulls.list', get: async () => ({ data: pr }) },
  issues: { listComments: 'issues.listComments',
    createComment: async args => calls.push(['createComment', args.body]),
    updateComment: async args => calls.push(['updateComment', args.body]) },
};
const github = { rest, paginate: async fn => fn === 'pulls.list' ? [pr]
  : existing === 'yes' ? [{ id: 9, user: { type: 'Bot', login: 'github-actions[bot]' }, body: '<!-- danger-report -->\n## Danger Report\nold' }] : [] };
const context = { repo: { owner: 'hashie', repo: 'hashie' }, serverUrl: 'https://github.com',
  payload: { workflow_run: run, repository: { id: 1 } } };
const core = { setFailed: m => calls.push(['setFailed', m]), notice: m => calls.push(['notice', m]) };
const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
new AsyncFunction('github', 'context', 'core', 'require', fs.readFileSync(scriptPath, 'utf8'))(github, context, core, require)
  .then(() => console.log(calls.length ? calls.map(([name, body]) => `${name}: ${body.split('\n').filter(l => l).slice(1, 4).join(' / ').slice(0, 110)}`).join('; ') : 'no call'));
