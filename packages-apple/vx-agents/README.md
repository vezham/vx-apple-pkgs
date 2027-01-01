# VxAgents

Loopback MCP, client setup and permission views. Add the VxAgents product from vx-apple-pkgs to the target that uses it.

Start LocalAgentServer with a host-provided bearer token and port. Dispatch validated requests in the handler. Keep tool registration, authorization, approval decisions, revocation and the lifetime of grants in the app. Stop the server when the user turns access off. The optional public demo callback is for public assets only.

AgentClient generates setup text for supported clients. AgentSetup masks the token until requested. AgentPermissionCard renders an approval and AgentSession groups consecutive AgentEvent values by caller and time. The host controls what goes into the activity log.
