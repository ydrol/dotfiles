# Home Assistant Ring push patch

A local patch to the `firebase-messaging` and `ring-doorbell` libraries inside the `homeassistant` Docker container. It
restores Ring push events (Ding and Motion) to Home Assistant (HA). The container's filesystem is replaced whenever the
container is recreated, so the patch must be reapplied after every HA update. The upstream report is
[home-assistant/core#192723](https://github.com/home-assistant/core/issues/192723).

## Symptom

The Ring doorbell's **Ding** event entity (`event.front_door_ding`) stayed at *Unknown*, and the **Motion** event entity
had not updated since September 2026. Over the same period, the **Last activity** sensor kept updating 30 to 90 seconds
after each event. The automation that rings the Reolink Chime triggers on `event.front_door_ding`, so it never ran.

The same symptom returned on 25 November 2026 with a different cause. A doorbell press at 17:15 appeared in the Ring
app as a Missed Ring, but `event.front_door_ding` did not change and the Chime did not ring.

## Cause

The fault has two causes, one in each library. Push decryption, in `firebase-messaging`, failed from September 2026 and
was fixed on 20 November 2026. Push parsing, in `ring-doorbell`, failed from 25 November 2026.

### Push decryption

The Ring integration gets polled data, such as Last activity, over HTTPS. It gets Ding and Motion only through push
messages, which Ring delivers through Google's Firebase Cloud Messaging (FCM) service. The `firebase-messaging` library
receives those messages and decrypts each one with two values sent alongside it: the sender's public key from the
`crypto-key` header, and the salt from the `encryption` header.

The library extracts those values by slicing a fixed number of characters off the start of each header (`[3:]` to strip
`dh=`, `[5:]` to strip `salt=`). The slicing works only while each header holds a single parameter. The Web Push
standard allows several, such as `dh=<key>;p256ecdsa=<key>`, and the evidence suggests that Ring's messages now carry
more than one, so everything after `dh=` reaches the Base64 decoder. The raw headers have not been logged, so their
exact contents are inferred, not observed. The values are also sent without trailing `=` padding, which the library's
decoder does not tolerate.

The first push message after startup therefore fails, and the library shuts its push client down altogether instead of
discarding that one message. The client stays down until HA restarts, and the next push message crashes it again.

The unpatched library logs this error:

```
ERROR (MainThread) [firebase_messaging.fcmpushclient] Unknown error: Incorrect padding, shutting down FcmPushClient.
  File ".../firebase_messaging/fcmpushclient.py", line 378, in _decrypt_raw_data
    crypto_key = urlsafe_b64decode(crypto_key_str.encode("ascii"))
binascii.Error: Incorrect padding
```

With only the padding fix applied, the same message fails one step later, because the decoded bytes are not a valid
key:

```
ERROR (MainThread) [firebase_messaging.fcmpushclient] Unknown error: Invalid EC key., shutting down FcmPushClient.
  File ".../http_ece/__init__.py", line 78, in derive_dh
ValueError: Invalid EC key.
```

Network access was ruled out: the container opens a TCP connection to `mtalk.google.com:5228` without error.

### Push parsing

Once a push message is decrypted, `ring-doorbell` converts it into an alert in `_get_ring_event`, which reads the alert
id from `event.ding.id` in the message data. Motion pushes from the **Back Door TW** camera (device kind `hp_cam_v1`)
carry `"version": "2.0.0"` and omit that field: their `ding` object holds only `created_at`, `subtype` and
`detection_type`. The lookup raises `KeyError`, and after three consecutive callback errors `firebase-messaging` shuts
its push client down. Motion pushes from the front doorbell still carried an id on 25 November 2026 and parsed
correctly.

Ring's AI video descriptions add a second push for each event. The first push carries `"description_provider":
"default"` and a body such as *There is a Person at your Back Door TW*. A few seconds later a second push, with the same
category `com.ring.pn.live-event.motion`, carries `"description_provider": "llm"` and a generated body such as *A person
is climbing the stairs.* Both pushes share the same `eventito.timestamp`.

On 25 November 2026 a front doorbell motion push at 12:55:33 reached HA, and a back camera push followed at 12:55:37.
No later push reached HA, so the push client most probably shut down on that back camera push. The time of the
shutdown was not logged at the default level, so it is inferred rather than observed. The 17:15 doorbell press was lost
because the client was down. FCM holds the messages that a client has not acknowledged and delivers them again at the
next connection, so every restart replayed the queued back camera pushes and shut the client down within three
seconds. The connection to `mtalk.google.com:5228` was absent while the client was down, although the log did not
contain `shutting down FcmPushClient`.

The unpatched library logs this error once for each failed push, followed by the shutdown:

```
ERROR (MainThread) [firebase_messaging.fcmpushclient] Unexpected exception calling notification callback
  File ".../ring_doorbell/listen/eventlistener.py", line 297, in _on_notification
    ring_event = self._get_ring_event(msg_data)
  File ".../ring_doorbell/listen/eventlistener.py", line 323, in _get_ring_event
KeyError: 'id'
ERROR (MainThread) [firebase_messaging.fcmpushclient] Shutting down push receiver due to 3 sequential errors of type ErrorType.NOTIFY
```

## Versions

| Component                 | Version   |
|---------------------------|-----------|
| Home Assistant            | 2026.11.2 |
| `firebase-messaging`      | 0.4.5     |
| `ring-doorbell`           | 0.9.14    |
| Python in container       | 3.14      |
| Ring push message payload | 2.0.0     |

The fault was first diagnosed on HA 2026.6.3. Updating to 2026.11.2 did not fix it, because that release still bundles
`firebase-messaging` 0.4.5.

## Patch

The patch has four parts, and all of them are needed.

| Part             | File and location                                                               | Change                                                                                                                                                                                         |
|------------------|---------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Padding          | `fcmpushclient.py`, `_decrypt_raw_data`                                         | Appends `b"========"` to the crypto key and the salt before Base64 decoding, as the library already does for its stored keys. Python ignores excess padding.                                  |
| Header parsing   | `fcmpushclient.py`, `_handle_data_message`, plus a new `_header_param` function | Replaces the fixed-length slices with a lookup that splits each header on `;` and `,` and returns the `dh` or `salt` value by name.                                                            |
| Alert id         | `eventlistener.py`, `_get_ring_event`                                           | Uses `event.ding.id` when present and `event.eventito.timestamp` otherwise. Both pushes for one event share that timestamp, so `ring-doorbell` treats the AI description push as an update. |
| Parse safety net | `eventlistener.py`, `_on_notification`                                          | Logs a push that `_get_ring_event` cannot parse as an *Unparseable Ring push* warning with its full payload, and skips it, so that one push cannot shut the push client down.                 |

Run each command below on the Docker host as a single line. When a long command wrapped as it was pasted, the file path
was lost and `sed` failed with `sed: -i requires an argument`.

1. Apply the padding fix:

   ```bash
   docker exec homeassistant sed -i -e 's/(crypto_key_str.encode("ascii"))/(crypto_key_str.encode("ascii") + b"========")/' -e 's/(salt_str.encode("ascii"))/(salt_str.encode("ascii") + b"========")/' /usr/local/lib/python3.14/site-packages/firebase_messaging/fcmpushclient.py
   ```

2. Apply the header-parsing fix with `patch_fcm_headers.py`. The script is listed at the end of this file. It saves a
   backup as `fcmpushclient.py.orig`, refuses to run if the two lines it replaces do not match exactly, and makes no
   change if it has already been applied. A command that pipes a local file into `docker exec` must be run by hand,
   because the Claude Code sandbox blocks the Docker socket for it.

   ```bash
   docker exec -i homeassistant python3 - < patch_fcm_headers.py
   ```

   The script prints `patched: …/fcmpushclient.py`.

3. Confirm that the patched module loads and parses a header with two parameters:

   ```bash
   docker exec homeassistant python3 -c "import firebase_messaging.fcmpushclient as f; print(f._header_param('dh=abc;p256ecdsa=xyz', 'dh'), f._header_param('salt=s1', 'salt'))"
   ```

   The command prints `abc s1`.

4. Apply the alert-id fix and the parse safety net with `patch_ring_event.py`, which is also listed at the end of this
   file. It saves a backup as `eventlistener.py.orig`, refuses to run if a line it replaces does not match exactly, and
   applies only the parts that are not already in place. Run it by hand, for the same reason as step 2.

   ```bash
   docker exec -i homeassistant python3 - < patch_ring_event.py
   ```

   The script prints `patched (2 change(s)): …/eventlistener.py`.

5. Confirm that both `ring-doorbell` changes are in place:

   ```bash
   docker exec homeassistant python3 -c "import inspect, ring_doorbell.listen.eventlistener as e; s=inspect.getsource(e); print('eventito' in s, 'Unparseable Ring push' in s)"
   ```

   The command prints `True True`.

6. Restart HA so that it loads the patched libraries:

   ```bash
   docker restart homeassistant
   ```

## Reapplying after an update

Run all six steps again after each HA update, or whenever the container is recreated. If a later image bundles a
different Python version, the `python3.14` part of the path in step 1 changes. The current path is shown by the
following command:

```bash
docker exec homeassistant python3 -c "import firebase_messaging, os; print(os.path.dirname(firebase_messaging.__file__))"
```

The two scripts locate their target files through the imported module, so they do not depend on the path.

If the lines that the patch replaces no longer match, the upstream library has changed. Check the installed versions
and the upstream issue before patching again:

```bash
docker exec homeassistant python3 -c "import importlib.metadata as m; print(m.version('firebase-messaging'), m.version('ring-doorbell'))"
```

## Verification

After the restart on 20 November 2026 at 00:00, the HA log did not record any `FcmPushClient` error. Before the patch,
the client crashed within seconds of each restart, on a message that FCM had queued for it. A doorbell press at 00:05
changed **TW Door Ding** from *Unknown* to 00:05:17 and rang the Reolink Chime. The Ding entity updated three times
between 00:05:17 and 00:05:21. The **Motion** entity still showed 5 September 2026 at that point, but it
recorded motion events from 08:55 onwards on 20 November 2026, which confirms that motion pushes reach HA.

On 26 November 2026, with only the parse safety net applied, the restart at 13:06 replayed six queued back camera
pushes from 12:55 to 12:57 on 25 November 2026. The log recorded each one as an *Unparseable Ring push* warning, and did
not record `Shutting down push receiver`. The alert-id fix was applied after that restart, and its effect has not yet
been verified.

To check the result after reapplying the patch, press the doorbell: **TW Door Ding** changes to the time of the press
within a few seconds, and the Chime rings. Successful pushes are not logged at the default log level, but the HA
database records each state change, and the following read-only query lists them:

```bash
docker exec homeassistant python3 -c "import sqlite3; c=sqlite3.connect('file:/config/home-assistant_v2.db?mode=ro', uri=True); q='select m.entity_id, s.state, datetime(s.last_updated_ts, \"unixepoch\") from states s join states_meta m on s.metadata_id=m.metadata_id where m.entity_id in (\"event.front_door_ding\",\"event.front_door_motion\") order by s.last_updated_ts desc limit 10'; [print(r) for r in c.execute(q)]"
```

If the push client has stopped, the HA log contains `shutting down FcmPushClient` for a decryption failure or
`Shutting down push receiver` for repeated callback errors, and an *Unparseable Ring push* warning shows the payload of
each push that was skipped:

```bash
docker logs homeassistant 2>&1 | grep -n -E "shutting down FcmPushClient|Shutting down push receiver|Unparseable Ring push"
```

A client that stopped without logging either line is detectable by its missing connection to FCM. The following
command prints one line for each established connection to port 5228, which is `146C` in the hexadecimal form that
`/proc/net/tcp` uses, and prints nothing while the client is down:

```bash
docker exec homeassistant python3 -c "[print(f, l.split()[1], l.split()[2]) for f in ('/proc/net/tcp','/proc/net/tcp6') for l in open(f).readlines()[1:] if l.split()[2].endswith(':146C') and l.split()[3]=='01']"
```

## Related changes on 19 November 2026

- In Ring Control Center, five stale HA client registrations were removed: two `ring-doorbell:HomeAssistant` entries
  and three `Qemu Python` entries. The Ring integration in HA was then re-authenticated.
- The automation that rings the Reolink Chime uses a State trigger on `event.front_door_ding` with
  `not_from: unavailable`, and runs the `reolink.play_chime` action on Chime1. The automation is described in full
  under [Automations](#automations).

## Automations

Two automations in `/config/automations.yaml` act on the Ring events. Both were in place on 20 November 2026.

### Duplicate Ding events

Ring delivers each doorbell press to HA as several Ding events within about four seconds, although the Ring app records
a single Missed Ring. The HA recorder database shows the following updates to `event.front_door_ding` on
20 November 2026:

| Press | Ding entity updates                      | Chime plays before the fix |
|-------|------------------------------------------|----------------------------|
| 19:44 | 19:44:53.345, 19:44:53.723, 19:44:56.881 | 2                          |
| 20:25 | 20:26:05.165, 20:26:06.211, 20:26:09.053 | 3                          |

The `ring-doorbell` library treats a push message as an update to an earlier alert, and discards it, only when the
alert id and the alert timestamp both match. The duplicates pass that check, probably because their timestamps differ,
but the alert ids have not been logged, so the cause is unconfirmed.

An automation in `single` mode ignores a trigger only while a run is still in progress. The `reolink.play_chime` action
returns as soon as the hub accepts the command, without waiting for the tune to finish, so a run completes in under a
second and each later duplicate starts a new run. At 19:44 the second update arrived 0.4 seconds after the first,
while the first run was still in progress, which is why that press played the chime twice rather than three times.

### Front Door Ring - Set Reolink Hub

The automation plays the `originaltune` ringtone on Chime1 for each doorbell press, then toggles
`number.reolink_home_hub_message_volume` between 40 and 41. A 10-second `delay` as its last action keeps each run in
progress until the duplicate Ding events have arrived, so `mode: single` discards them, and `max_exceeded: silent` stops
HA from logging an *Already running* warning for each one. A second genuine press within 10 seconds of the first does
not play the chime.

```yaml
alias: Front Door Ring - Set Reolink Hub
triggers:
  - trigger: state
    entity_id:
      - event.front_door_ding
    not_from: unavailable
actions:
  - action: reolink.play_chime
    data:
      device_id:
        - 0d858487d587251ae9359ba3cc083ec8
      ringtone: originaltune
  - action: number.set_value
    target:
      entity_id: number.reolink_home_hub_message_volume
    data:
      value: >
        {{ 40 if states('number.reolink_home_hub_message_volume') | int != 40
        else 41 }}
  - delay: "00:00:10"
mode: single
max_exceeded: silent
```

### Front door – motion without a ring

The automation plays the `waybackhome` ringtone on Chime1 when someone approaches the door but does not press the
doorbell. The Ring app labels such an event *Person Detected*, but HA cannot make the same distinction: the Ring
integration's Motion event entity has the single event type `motion`, and the `ring-doorbell` library's alert does not
carry Ring's detection type. The automation therefore triggers on any motion event that Ring pushes to HA.

Each motion event starts a run, unless a Ding event occurred in the previous two minutes, because Ring sends motion
events alongside each doorbell press. The run waits 20 seconds for a Ding event and plays the chime only if none
arrives. On 20 November 2026 the first Ding came 5, 12 and 11 seconds after the first motion event of the presses at
09:46, 19:44 and 20:25, so the 20-second wait leaves about 8 seconds of margin. Raise the wait to 30 seconds if the
chime plays for visitors who did ring.

```yaml
alias: Front door – motion without a ring
triggers:
  - trigger: state
    entity_id: event.front_door_motion
    not_from: unavailable
conditions:
  - condition: template
    value_template: >
      {{ states('event.front_door_ding') in ['unknown', 'unavailable']
         or now() - as_datetime(states('event.front_door_ding')) > timedelta(minutes=2) }}
actions:
  - wait_for_trigger:
      - trigger: state
        entity_id: event.front_door_ding
        not_from: unavailable
    timeout: "00:00:20"
    continue_on_timeout: true
  - if:
      - condition: template
        value_template: "{{ wait.trigger is none }}"
    then:
      - action: number.set_value
        target:
          entity_id: number.reolink_home_hub_message_volume
        data:
          value: >
            {{ 40 if states('number.reolink_home_hub_message_volume') | int != 40
            else 41 }}
      - action: reolink.play_chime
        data:
          device_id:
            - 0d858487d587251ae9359ba3cc083ec8
          ringtone: waybackhome
mode: single
```

## Open work

- Verify the alert-id fix: after a restart, motion at the back camera and a doorbell press should each update their
  event entity once, and the log should not contain an *Unparseable Ring push* warning. Once the fix is confirmed, lower
  that warning to debug level, because each push that Ring changes in future would otherwise log its full payload.
- Post the findings on [home-assistant/core#192723](https://github.com/home-assistant/core/issues/192723), including
  the duplicate Ding events and the version 2.0.0 payloads without `event.ding.id`. Report the payload change to the
  `python-ring-doorbell` project too, with one payload from which the location id, the `riid` and the snapshot UUIDs
  have been removed. Remove each part of this patch once a fixed `firebase-messaging` or `ring-doorbell` ships in HA.
- Confirm whether the duplicate Ding events share an alert id. Before a doorbell press, run the `logger.set_level`
  action with `ring_doorbell: debug` and `firebase_messaging: debug`, then read the raw alerts in the HA log. The log
  level reverts at the next restart.
- To make the motion automation fire only for people, turn off the *Other Motion* alert type in the Ring app's Smart
  Alerts and keep *People* on. Whether Ring then stops sending the other motion events to HA has not been tested.
- Add `max_exceeded: silent` to the motion automation. Its runs are still logging an *Already running* warning for
  each repeated motion event.
- The HA log recorded `Unexpected exception during read` from `firebase_messaging.fcmpushclient` at 03:58 and 12:47 on
  20 November 2026, and a server Close message at 15:39. Ding and Motion events arrived after each one, so the push
  client recovered. Watch for a recurrence that does not recover.

## patch_fcm_headers.py

```python
"""Patch firebase_messaging to read dh= and salt= from multi-parameter push headers.

Runs inside the homeassistant container: docker exec -i homeassistant python3 - < patch_fcm_headers.py
"""

import shutil
from pathlib import Path

import firebase_messaging

TARGET = Path(firebase_messaging.__file__).parent / "fcmpushclient.py"
BACKUP = TARGET.with_suffix(".py.orig")

REPLACEMENTS = {
    'crypto_key = self._app_data_by_key(msg, "crypto-key")[3:]  # strip dh=':
        'crypto_key = _header_param(self._app_data_by_key(msg, "crypto-key"), "dh")',
    'salt = self._app_data_by_key(msg, "encryption")[5:]  # strip salt=':
        'salt = _header_param(self._app_data_by_key(msg, "encryption"), "salt")',
}

HELPER = '''

def _header_param(header: str, name: str) -> str:
    """Return one named value from a Crypto-Key or Encryption header."""
    for part in header.replace(",", ";").split(";"):
        key, _, value = part.strip().partition("=")
        if key == name:
            return value
    raise ValueError(f"{name}= not found in push header")
'''


def main() -> None:
    """Apply the header-parsing patch once, keeping a backup of the original file."""
    source = TARGET.read_text()
    if "def _header_param(" in source:
        print(f"already patched: {TARGET}")
        return
    for old in REPLACEMENTS:
        if source.count(old) != 1:
            raise SystemExit(f"expected exactly one match for: {old}")
    if not BACKUP.exists():
        shutil.copy2(TARGET, BACKUP)
    for old, new in REPLACEMENTS.items():
        source = source.replace(old, new)
    TARGET.write_text(source.rstrip("\n") + "\n" + HELPER)
    print(f"patched: {TARGET}")


main()
```

## patch_ring_event.py

```python
"""Parse Ring pushes that omit event.ding.id, and stop any other unparseable push shutting down the listener.

Runs inside the homeassistant container: docker exec -i homeassistant python3 - < patch_ring_event.py
"""

import shutil
from pathlib import Path

import ring_doorbell.listen.eventlistener as eventlistener

TARGET = Path(eventlistener.__file__)
BACKUP = TARGET.with_suffix(".py.orig")

# Version 2.0.0 pushes drop ding.id; eventito.timestamp is shared by an event's
# first push and its follow-up AI description, so it deduplicates the same way.
PATCHES = [
    (
        '        event_id = int(event["ding"]["id"])\n',
        '        event_id = int(event["ding"].get("id") or event["eventito"]["timestamp"])\n',
    ),
    (
        "            ring_event = self._get_ring_event(msg_data)\n",
        """            try:
                ring_event = self._get_ring_event(msg_data)
            except (KeyError, TypeError, ValueError):
                _logger.warning("Unparseable Ring push, skipped:\\n%s", json.dumps(msg_data))
                ring_event = None
""",
    ),
]


def main() -> None:
    """Apply each patch once, keeping a backup of the original file."""
    source = TARGET.read_text()
    pending = [(old, new) for old, new in PATCHES if new not in source]
    if not pending:
        print(f"already patched: {TARGET}")
        return
    for old, _ in pending:
        if source.count(old) != 1:
            raise SystemExit(f"expected exactly one match for: {old.strip()}")
    if not BACKUP.exists():
        shutil.copy2(TARGET, BACKUP)
    for old, new in pending:
        source = source.replace(old, new)
    TARGET.write_text(source)
    print(f"patched ({len(pending)} change(s)): {TARGET}")


main()
```
