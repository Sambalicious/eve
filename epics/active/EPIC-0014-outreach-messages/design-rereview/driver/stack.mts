import globalSetup from "/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0014-backend/epic-0014-design-rereview/apps/e2e/support/global-setup.ts"

const teardown = await globalSetup()
process.stdout.write("REREVIEW14 STACK READY\n")
const stop = async () => {
  await teardown()
  process.exit(0)
}
process.on("SIGTERM", stop)
process.on("SIGINT", stop)
setInterval(() => {}, 1 << 30)
