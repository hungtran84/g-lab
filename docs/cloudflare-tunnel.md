# Public access to glab-web

The `glab-web` frontend is exposed through a Cloudflare quick tunnel, so it can be opened without `kubectl port-forward`.

The `glab-web` Application deploys one `cloudflared` pod in the `glab-platform` namespace, next to `glab-web`. The pod runs `cloudflared tunnel --url http://glab-web.glab-platform.svc.cluster.local:80` and opens an outbound connection to Cloudflare. No public IP, LoadBalancer, or Cloudflare account is needed. The manifest is `gitops/apps/dev/glab-web/cloudflared.yaml`, and it requests 50m CPU and 64Mi memory.

Read the public URL from the pod logs:

```bash
kubectl -n glab-platform logs deploy/cloudflared | grep trycloudflare
```

Keep these limits in mind:

- The URL is a random `https://<name>.trycloudflare.com` hostname. It changes every time the `cloudflared` pod restarts or is recreated, so read the logs again after a restart.
- The URL is public and has no authentication. Anyone who knows it can open the frontend. Do not share it widely, and remove the tunnel when it is no longer needed.
- Quick tunnels are meant for testing. For a stable hostname with Cloudflare Access in front, use a named tunnel on a domain in a Cloudflare account.

To remove the tunnel, delete `cloudflared.yaml` from the `glab-web` kustomization in Git. Argo CD prunes the Deployment because the `glab-web` Application has the `resources-finalizer.argocd.argoproj.io` finalizer.
