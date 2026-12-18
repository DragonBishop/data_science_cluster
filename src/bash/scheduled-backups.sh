#!/usr/bin/env bash

# The resource version protects a concurrent change by an operator
set_backup_pause() {
    local action=$1 backups name version suspended owner marker suspend patch
    backups=$(kubectl get scheduledbackup -n databases -o 'jsonpath={range .items[?(@.spec.cluster.name=="postgres-cluster")]}{.metadata.name}{"|"}{.metadata.resourceVersion}{"|"}{.spec.suspend}{"|"}{.metadata.labels.data-cluster/paused-by}{"\n"}{end}') || return 1
    while IFS='|' read -r name version suspended owner; do
        [[ -n $name ]] || continue
        if [[ $action == pause ]]; then
            [[ $suspended != true ]] || continue
            marker='"shutdown"'
            suspend=true
        else
            [[ $owner == shutdown ]] || continue
            marker=null
            suspend=false
        fi
        printf -v patch '{"metadata":{"resourceVersion":"%s","labels":{"data-cluster/paused-by":%s}},"spec":{"suspend":%s}}' \
            "$version" "$marker" "$suspend"
        kubectl patch "scheduledbackup/$name" -n databases --type merge -p "$patch" || return 1
    done <<< "$backups"
}
