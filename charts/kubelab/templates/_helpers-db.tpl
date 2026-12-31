
{{/* Database helpers. . is the root context. */}}
{{- define "kubelab.db" -}}
{{- .Values.global.database | default dict -}}
{{- end }}

{{- define "kubelab.dbMode" -}}
{{- (.Values.global.database | default dict) | dig "mode" "sqlite" -}}
{{- end }}

{{/* True when the bundled database uses CloudNativePG (CRD must be installed). */}}
{{- define "kubelab.dbCNPG" -}}
{{- $db := (.Values.global.database | default dict) -}}
{{- if and (eq (include "kubelab.dbMode" .) "bundled") (eq ($db.bundled | default dict | dig "type" "postgres") "cnpg") -}}true{{- end -}}
{{- end }}

{{/* Environment variables for glab-api. Empty in sqlite mode (API default: no database). */}}
{{- define "kubelab.databaseEnv" -}}
{{- $db := (.Values.global.database | default dict) -}}
{{- $mode := include "kubelab.dbMode" . -}}
{{- if eq $mode "external" -}}
{{- $ext := $db.external | default dict -}}
{{- $csql := $ext.cloudsql | default dict -}}
- name: DB_DRIVER
  value: postgres
{{- if $csql.enabled }}
- name: CLOUDSQL_INSTANCE
  value: {{ required "global.database.external.cloudsql.instance is required" $csql.instance | quote }}
- name: CLOUDSQL_IAM_AUTH
  value: {{ $csql.iamAuth | default false | quote }}
- name: CLOUDSQL_PRIVATE_IP
  value: {{ $csql.privateIP | default false | quote }}
- name: DB_USER
  value: {{ required "global.database.external.cloudsql.user is required" $csql.user | quote }}
- name: DB_NAME
  value: {{ $csql.name | default "kubelab" | quote }}
{{- else }}
{{- $ref := $ext.existingSecret | default dict }}
- name: DATABASE_URL
  valueFrom:
    secretKeyRef:
      name: {{ $ref.name | default "kubelab-database" }}
      key: {{ $ref.key | default "DATABASE_URL" }}
{{- end }}
- name: DB_SIMPLE_PROTOCOL
  value: {{ $ext.simpleProtocol | default false | quote }}
{{ else if eq $mode "bundled" }}
- name: DB_DRIVER
  value: postgres
{{ if eq (include "kubelab.dbCNPG" .) "true" }}
- name: DATABASE_URL
  valueFrom:
    secretKeyRef:
      name: {{ ($db.bundled | default dict).name | default "kubelab-db" }}-app
      key: uri
{{ else }}
{{- $b := $db.bundled | default dict -}}
{{- $auth := $b.auth | default dict -}}
- name: DB_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $auth.existingSecret | default "kubelab-db" }}
      key: {{ $auth.secretKeys.password | default "password" }}
- name: DATABASE_URL
  value: {{ printf "postgres://%s:$(DB_PASSWORD)@%s.%s.svc:5432/%s?sslmode=disable" ($auth.username | default "kubelab") ($b.name | default "kubelab-db") .Release.Namespace ($auth.database | default "kubelab") | quote }}
{{- end }}
{{- else if ne $mode "sqlite" -}}
{{- fail (printf "global.database.mode must be sqlite, bundled or external, got %q" $mode) -}}
{{- end }}
{{- end }}
