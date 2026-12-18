# Gives each new shell the current Postgres and MLflow logins
if [[ -r /var/run/secrets/logins/username ]]; then
  PGUSER=$(< /var/run/secrets/logins/username)
  PGPASSWORD=$(< /var/run/secrets/logins/password)
  MLFLOW_TRACKING_USERNAME=$(< /var/run/secrets/logins/mlflow-username)
  MLFLOW_TRACKING_PASSWORD=$(< /var/run/secrets/logins/mlflow-password)
  export PGUSER PGPASSWORD MLFLOW_TRACKING_USERNAME MLFLOW_TRACKING_PASSWORD
  export DESTINATION__POSTGRES__CREDENTIALS__USERNAME=$PGUSER
  export DESTINATION__POSTGRES__CREDENTIALS__PASSWORD=$PGPASSWORD
fi
