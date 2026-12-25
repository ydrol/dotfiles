# lordy-chat examples

These samples are not taken from Andy's chat history, which hasn't been reviewed yet. Each one is a sample from `../lordy-voice/examples.md`, rewritten into the chat shape that `SKILL.md` describes: summary first, then bullets for the detail. The wording stays as close to Andy's 2024 originals as the shape allows. Replace these samples with real anonymised chat messages once a Google Chat export is available.

## Colleagues

**Status reassurance (client PM)**
> All going well so far:
> - XML backups: done
> - Validation and dry runs: passed
>
> So no actual data changed - just getting "ducks in a row".

**Questioning past advice (colleagues)**
> Quick question - do we have a paper trail on using an admin account for the [client] integration? They're saying Devoteam advised it because an account with lower roles didn't work.

**Asking specialists (Devoteam CMDB team)**
> Hi chaps, can you sanity-check my answers to a customer CMDB question before I go back to them? I'm not a CMDB specialist, so [colleague] suggested I run it by you.
> - [Question 1]: I _think_ [answer].
> - [Question 2]: I _think_ [answer].
>
> Happy to jump on a call if easier.

**Candid escalation (account manager)**
> FYI: the end client's PM is chasing and I appear to have gone radio silent. Can someone ask [client] to tell the end client the situation? I don't want to contact them directly as they're separate from [client].

**Checking before replying to the client (account team)**
> They now want LDAPS, which is sensible short term as plain LDAP is a risk. Shall I get back to them with that?

**Incident synopsis (programme manager)**
> Welcome back! Fixed - it was a whitelisting issue:
> - *The issue:* the integration wasn't whitelisted for [client] users in the [client] security config.
> - *The solution:* [client] security added the integration's GCP project as a trusted project.
>
> Note this is between users, the proxy and Google - it doesn't relate to ServiceNow directly.

**Light touch (colleague)**
> Ooh, that's interesting - it appeared in the 2nd screenshot but not the first! Foolproof now - thanks [name].

## Client contacts

**Recommending caution (client service owner)**
> Hi [name], I think we should disable the chatbot app in dev and test until we decide next steps, as it has internet-facing components. Impact:
> - Google: the chatbot stops working in dev and test.
> - ServiceNow: no impact, as it only responds to received messages.
>
> OK to proceed?

**Pushing back with evidence (client group)**
> I've rechecked the sales data and still can't see any [concession] sales coming from [client ERP]. Can you send an example of one in the [client ERP] table?

**Options for the client to choose (client test lead)**
> Does the migration script need to change when this characteristic isn't present? If so, which:
> - a) reject the migration (current behaviour)
> - b) migrate the order without creating the missing characteristic
> - c) something else?

**Chaser (client group)**
> Any feedback on our proposed solution ahead of tomorrow's meeting?

**Guarding scope (client product manager)**
> [Client user]'s clarification looks like a new requirement. Does [client] need to raise a new demand?
