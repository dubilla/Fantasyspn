module.exports = {
  apps: [
    {
      name: "fantasyspn-wrapup",
      script: `${__dirname}/run`,
      args: "--scheduled",
      interpreter: "bash",
      cron_restart: "0 7 * * 1",
      autorestart: false,
      time: true
    }
  ]
}
