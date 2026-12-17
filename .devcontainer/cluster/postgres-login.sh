# Gives each new shell the current Postgres login
if [[ -r /var/run/secrets/postgres-login/username ]]; then
  PGUSER=$(< /var/run/secrets/postgres-login/username)
  PGPASSWORD=$(< /var/run/secrets/postgres-login/password)
  export PGUSER PGPASSWORD
  export DESTINATION__POSTGRES__CREDENTIALS__USERNAME=$PGUSER
  export DESTINATION__POSTGRES__CREDENTIALS__PASSWORD=$PGPASSWORD
fi
