# lordy-voice examples

These samples are Andy's own 2024 writing, taken from sent mail and Google Docs. They have been anonymised: names are replaced with roles, clients with `[client]`, and figures are removed. Obvious typos have been corrected; wording and punctuation are otherwise unchanged. Each heading gives the situation and the audience.

## Client email

**Opening a proposal after a call (client technical lead)**
> As we discussed on Wednesday's call, we can now improve ServiceNow's invoice generation capability, eliminating the need for a MID Server. This simplifies the architecture, and potentially reduces cost and enhances security if [client] then proceed with the Azure AD CR.

**Recommending caution (client service owner)**
> As the integration has some internet-facing components, I think it would be wise to disable the app in the dev and test environments until we decide the next steps with this integration.
>
> The impact of disabling the chatbot application is as follows:
> - Google: The chatbot will stop working in dev and test.
> - ServiceNow: No impact - as SN only responds to received messages.
>
> Please advise if we should proceed with disabling the application.

**Clarifying, then asking for a decision (client product manager)**
> I think there may be some confusion between the following fields: … I think we should change the form to hide these credential fields from the agents. *Should we do this?*

**Clarifying the question, then answering firmly (client product owner)**
> Are you asking if - once we migrate user and group provisioning from on-prem AD to Azure AD - the MID Server application can be moved to an Azure VM and continue to generate the invoices from there? If so the answer is yes. Would you like us to also assist with this additional migration?

**Reassurance (client IT)**
> Hi [name], this should be OK. An IP address change alone should need, at most, a small re-registration in ServiceNow. The main thing to ensure is the new MID Server location has a route to the cloud-based ServiceNow instance.

**Pushing back with evidence (client group)**
> I've rechecked the sales data and still cannot see any [concession] sales coming from [client ERP]. I've looked for sales that match any of the following conditions: … but there are no results. Please can you provide an example of a [concession] sale in the [client ERP] table?

**Admitting an error (client group)**
> [Concession type] use their own tills rather than [client] tills. This is why the sales were not in [client ERP]. I had incorrectly thought that these sales came from [client ERP] before reviewing this. It was beneficial to check this is still the case.

**Guarding scope (client product manager)**
> The clarification from [client user] looks like a new/refined requirement. Do [client] need to raise a new demand next?

**Pushing back on a new ask (client manager)**
> It's possible but it will require some additional effort and [client] would first need to provide an example/mock-up of a "multi-commission" invoice format that covers all commission adjustment scenarios. However, a phased approach also introduces duplication of testing and release efforts.

**Bad news, scope reduced (client analyst)**
> Hi [name], this issue should be fixed now. Due to timescales, the fix means that a single adjustment can only be entered against one SKU, not multiple as originally planned. However, having multiple SKUs on the same adjustment was a "nice to have". The main requirement for SKU-based commission is still met.

**Completion, deadline and end of budget (client product manager)**
> The development for the Google Drive attachments is now completed. With the remaining half-day I plan to update the documentation and migrate into test today. If [client] can provide the staging configuration requested before [time] today, those details can also be included; otherwise [client] will have to implement and migrate the staging configuration as a separate activity.
>
> Unfortunately, after today we do not have any additional budget to consider enhancements (eg the additional attachment dialog suggested in the demo) or for UAT support.

**Options for the client to choose (client test lead)**
> Please confirm if a change is required in the script to migrate orders if this characteristic is not present, and if so what to do:
> a) reject the migration (current behaviour)
> b) ignore and continue to migrate the order without creating the missing characteristic
> c) something else?

**Checking authority before going live (client architect)**
> Live migrations are planned this week. Is there a [client] change process I need to follow for each migration? And do I have authorisation to:
> a) migrate the migration script into production
> b) run the script against Service Orders

**Technical diagnosis (client architect)**
> I joined the 3pm call. It looks like a *Cease Order* was failing because [partner system] was expecting "consumer" information to include their *partnerId*. ServiceNow was not sending this field. The team need to determine if this field is really required by the upstream systems consuming ServiceNow.

**Status reassurance (client PM)**
> Hi [name], all going well so far. XML backups, validation and dry runs passed OK. So no actual data changed - just getting "ducks in a row".

**Pointed pushback on an escalation (client stakeholder)**
> Incorporating the IRE document into a single CMDB document was explained to [client lead]. The retired document was updated to indicate it was superseded by the newer document, and it was also removed from the document index. I also explained this as a direct response to recent [client] comments during the document review, and I would have been happy to explain if the above actions and reasons were not entirely clear. I would like to fully understand why this action was included in what appears to be an escalation.

**Chaser (client group)**
> Hi all, Hope you are keeping cool in this weather! Any feedback on our proposed solution ahead of tomorrow's meeting?

**Saying no (recruiter)**
> Hi [name], I'm not responsible for recruitment. Kind Regards, Andy

## Internal email

**Incident synopsis (programme manager)**
> Welcome back! *The issue* was that the integration was not whitelisted for use by [client] users in the [client] security config. *The solution* was for [client] security to add the integration's GCP project as a trusted project. Note that this security mechanism is between users, the proxy and Google - it does not relate to ServiceNow directly.

**Challenging an escalation (account team)**
> I think the issues have been fixed but the business is still discussing them - is this a testing & comms issue? Or are issues still occurring in production in the last 10 days?

**Checking before replying to the client (account team)**
> It looks like they now want LDAPS, which is a sensible thing to do short term, as plain LDAP is a risk. … Shall I get back to them with the above?

**Questioning past advice (colleagues)**
> A quick question - we are using an admin account for the integration. [client] is saying Devoteam advised using an admin account because one with lower roles did not work. Do we have a paper trail on this decision?

**Risk warning (project manager)**
> Hi, please be aware a clone back from production can impact integrations in the following areas: … Please ensure all relevant data preservers for service accounts, basic credentials and OAuth secrets are in place before cloning.

**Asking specialists (Devoteam CMDB team)**
> Hi chaps, I'm not a CMDB specialist so [colleague] has suggested I run the following by you before going back to the customer. … I *think* the answers to the above are: … Happy to have a call if it makes things easier.

**Candid escalation (account manager)**
> FYI: my first and last email today :) See below - the end client's PM is chasing and I appear to have gone radio silent. Appreciate the commercials around this but this also potentially reflects on me too. Can someone ask [client] to tell the end client the situation? I don't want to contact them directly as they are separate from [client].

**Light touch (colleague)**
> Ooh, that's interesting - it appeared in the 2nd screenshot but not the first! Foolproof now - thanks [name].

**Peer feedback**
> This was in some ways a challenging customer but [colleague] was always professional, and personable. … I would be happy to have him in my team again.

## Documents

**Recommendation paper (client architects)**
> Overall, from a technical perspective, my recommendation is to avoid using the Remote Instance Spoke for generic eBonding integrations. If the customer insists on using the Remote Instance Spoke and has a very limited use case for only interacting with a single partner instance, then this is feasible, but additional actions will still need to be developed to deliver a dependable integration.

> At the time of writing, there is no clean support for multiple endpoints. This is the primary reason to avoid using the Remote Instance Spoke for integrations.

> For simplicity I would also suggest this local credential just uses Basic Authentication, as this would avoid the need for token renewal during development. This credential would not be used outside of the development environment.

**Technical reference (engineers)**
> Typically the last page of a paginated API will be smaller than the page size (or zero, indicating the previous page was the last page). However, with ServiceNow, ACLs may remove rows from any page, so one of the following approaches is recommended to detect the last page.

**Comparison conclusion (client)**
> iText7 is an improvement over iText5 but it still does not have the same level of CSS support as wkhtmltopdf. However, with some changes to the source CSS/HTML it is possible to regenerate the invoices without a MID Server. This will need to be tested for instance and node performance.

**Estimate with risk (client)**
> We can reduce to [n] days without using an additional temporary instance, but this adds considerable risk to delivery. The risks of not using a third instance are: … The promotion sequence is not tested prior to production promotion.

**Discovery questions (client)**
> What level of business disruption is acceptable for the MVP in the event of a short outage (minutes)?
> For the MVP, can we tolerate longer outages (days or more) if it guarantees message delivery sequence through an asynchronous message queue?

**Internal note**
> In my experience there are usually two reasons the string is already escaped: … IMO a new RESTMessageV3 constructor should be provided with cleaner usage.

> I have some random questions/musings on DevOps and ServiceNow - but I've never worked on a proper CI/CD DevOps process, so feel free to ignore and/or correct :) There seems to be a gap in ServiceNow for unit testing, more so now we are in the low-code/no-code world I guess.

## Musings

> Over the last 30 years I've continually had to retrain myself in new IT technologies. I am, admittedly, a bit of a cynic when it comes to marketing vs technology, and nowhere more so than GenAI. Seeing ChatGPT struggling to count how many r's are in "strawberry" doesn't help.

> You have to learn new concepts as languages and libraries evolve. Often I've stumbled across a better approach to one thing while I'm researching another. But GenAI spoon-feeds you the next thing - there is no browsing the menu.

> My biggest issue with AI is it frequently makes incorrect inferences, but the voice and tone projected to the user is one of absolute certainty. I think this will lead to faulty decision-making until these models improve. Their scope should be carefully controlled and IMO the voice should be changed to communicate the level of confidence.
>
> What does double-check mean in the context of AI?
