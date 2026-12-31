{{/* Environment variables that select the scenario source. */}}
{{- define "kubelab.scenarioEnv" -}}
{{- $s := .Values.scenarios.source -}}
- name: SCENARIO_SOURCE
  value: {{ $s | quote }}
{{- if eq $s "oci" }}
- name: SCENARIO_OCI_REF
  value: {{ .Values.scenarios.oci.ref | quote }}
- name: SCENARIO_CACHE_DIR
  value: /scenarios
{{- else if eq $s "configmap" }}
- name: SCENARIO_DIR
  value: /scenarios
{{- end }}
{{- end }}

{{/* Volume mounts for the scenario source. */}}
{{- define "kubelab.scenarioMounts" -}}
{{- $s := .Values.scenarios.source -}}
{{- if or (eq $s "oci") (eq $s "configmap") }}
- name: scenarios
  mountPath: /scenarios
{{- end }}
{{- end }}

{{/* Volumes for the scenario source. */}}
{{- define "kubelab.scenarioVolumes" -}}
{{- $s := .Values.scenarios.source -}}
{{- if eq $s "oci" }}
- name: scenarios
  emptyDir: {}
{{- else if eq $s "configmap" }}
- name: scenarios
  configMap:
    name: {{ .Values.scenarios.configMap.name }}
    items:
      {{- range $path, $_ := .Files.Glob "scenarios/**" }}
      - key: {{ $path | replace "/" "__" }}
        path: {{ trimPrefix "scenarios/" $path }}
      {{- end }}
{{- end }}
{{- end }}

{{- define "kubelab.imagePullSecrets" -}}
{{- with .Values.imagePullSecrets }}
imagePullSecrets:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}
