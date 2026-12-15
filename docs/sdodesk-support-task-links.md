# SDOdesk support task link prototype

Example link: **sdodesk://support-task/123**. The only parameter is a positive
numeric task ID. The link opens a preview in the Windows/macOS desktop client
and does not resolve a device, disclose a session token, or start remote access.

In the preview, **Проверить заявку** makes a read-only request to the explicitly
configured SDOdesk HTTPS API:

- Method and path: GET /api/sdo/support-tasks/<task_id>
- Authentication: the existing SDOdesk session, with no redirects.
- Success: HTTP 200 with a JSON object such as
  {"task_id":123,"device_name":"Test work station"}
- HTTP 401 asks the operator to sign in again; 403 and 404 do not disclose the
  device.

The endpoint is a contract for the next stage, not present on the deployed
service. The server must validate the SDOdesk session, verify the operator's
support role and access to that specific Bitrix24 task, and resolve the computer
from a server-side mapping. Do not trust a peer ID passed in a URI. The preview
does not request a ticket or support remote sessions. A later connection action
must require a fresh authorized grant and explicit approval on the employee's PC.

For an integration smoke test use a test portal, a dummy task and a test API.
Check a link when the app is closed and when it is already open (Windows and
macOS). Check a non-support user, another team's task, offline API, expired
session and link with extra parameters. Check whether the portal accepts a
custom URI; if not, use an internal landing page that only opens the app after
an operator's local click. The link does not require the deployment address,
webhook, configuration key or password.
