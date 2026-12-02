module.exports = {
  apps: [
    {
      name: "edmundo-site",
      cwd: __dirname,
      script: "dist-server/index.js",
      node_args: "--env-file=.env",
      instances: 1,
      exec_mode: "fork",
      autorestart: true,
      max_restarts: 10,
      restart_delay: 2000,
      env_production: {
        NODE_ENV: "production",
        PORT: process.env.PORT || "4000"
      }
    }
  ]
};
