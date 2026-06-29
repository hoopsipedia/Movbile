# Fiserv POC — Success Criteria & Environment Scoping Notes

> **Status:** Draft for kickoff workshop · **Owner:** Gambit (josh.davis@gambit.security) · **Date:** 2026-06-29
> **Classification:** GAMBIT CONFIDENTIAL
>
> Purpose: define what a successful proof-of-concept looks like, pick the cloud environment to run it in, and capture the open questions to resolve during the scoping session. Combines (a) independently-verified research on Fiserv's recent acquisitions and cloud footprint with (b) the Environment Scoping Form so we can fill it in live with the client.

---

## 1. Engagement context

Gambit runs a read-only, cyber-resilience / recovery assessment: we connect to the client's cloud accounts via one cross-account **read-only role per cloud** (metadata only — no agents, no writes, nothing deployed). The POC targets one or more of Fiserv's recently-acquired platforms to prove out that connection and the assessment workflow before a full engagement.

The decision this doc drives: **which cloud environment do we stand the POC up against**, and **which acquired platform(s) are realistic, hostable targets** vs. dead ends.

---

## 2. Verified findings (research, independently checked)

### 2.1 Recent Fiserv acquisitions (newest first, as of mid-2026)

| Deal | Date (verified) | Type | Hostable platform to assess? | Confidence |
|------|-----------------|------|------------------------------|------------|
| **StoneCastle Cash Management** | Completed **Dec 17, 2025** | Insured-deposit / liquidity SaaS | **Yes** — standalone platform | High |
| **TD Bank merchant portfolio (Canada)** | Oct 2025 | Merchant book folded into Clover | No — customer book, not a stack | High |
| **Smith Consulting Group** | Announced **Sep 25, 2025** | Consulting firm (~70 staff, Lake Mary FL) | **No** — people/services, no platform | High |
| **CardFree** | Announced **Sep 4, 2025** | Order / pay / loyalty SaaS → Clover + Commerce Hub | **Yes** — standalone platform | High |
| AIB Merchant Services (rem. 49.9%) | Jun 2025 | Merchant acquirer (Ireland) | Possible (older) | High |

**Exclude from "acquisitions":** The **May 13, 2026 Bridgeport Partners deal is a divestiture-style joint venture** (Fiserv *hands off* ATM Managed Services, Cash & Logistics, MoneyPass — Bridgeport takes operational control). It is not an inbound acquisition. Verified 3-0. Do not scope it as a POC target.

**Correction logged:** An earlier pass dated Smith Consulting Group to "~April 2026" — that is wrong; it is **September 2025**, and Smith is a *consultancy* with no platform to assess. The two realistic platform targets are **CardFree** and **StoneCastle**.

### 2.2 Fiserv cloud landscape (governs POC placement)

Product-level hosting for CardFree and StoneCastle is **not publicly disclosed** — this is the key unknown to close with the client (see §4). What *is* documented is Fiserv's enterprise cloud posture:

| Provider | Role at Fiserv | Confidence |
|----------|----------------|------------|
| **Microsoft Azure** | **Primary public cloud** — Enterprise Payments Platform on Azure; hybrid cloud + Microsoft security tooling. Commerce Hub / payments workloads live here. | High |
| **AWS** | Core-banking lane — **Finxact** cloud-native on AWS (Marketplace, AWS Partner); **DNA** core on AWS for DR/backup | High |
| **Snowflake** | Data / analytics modernization layer | Medium |
| **Google Cloud** | **No hosting footprint** — only Google *Pay* acceptance integration | High (negative) |

---

## 3. POC success criteria

The POC is successful if **all** of the following are met:

- [ ] **SC-1 — Access established.** A read-only cross-account role is provisioned in the target cloud and Gambit can authenticate and enumerate metadata, with zero write capability and no deployed agents.
- [ ] **SC-2 — Target confirmed.** At least one realistic platform target (**CardFree** and/or **StoneCastle**) is identified in a real account, with its hosting cloud confirmed by the client (closing the §2.2 unknown).
- [ ] **SC-3 — Inventory produced.** Gambit returns a metadata inventory of in-scope accounts/subscriptions/projects: compute, storage, databases, backup/snapshot config, and Kubernetes clusters in scope.
- [ ] **SC-4 — Backup/recovery posture mapped.** Backup and data-protection tooling (cloud-native and external) protecting the target platform is enumerated and its coverage characterized.
- [ ] **SC-5 — Right cloud chosen.** The POC runs in the cloud that actually hosts the target workload — **Azure** for CardFree / Commerce Hub–adjacent assets; **AWS** for any Finxact/DNA core-banking scope. (Not GCP.)
- [ ] **SC-6 — Recovery target articulated.** A concrete recovery objective (RTO/RPO or equivalent) for the assessed workload is agreed with the client.
- [ ] **SC-7 — Scope tightened.** The Environment Scoping Form is completed and signed off, with provisioning owner and target date.

**Recommended default:** stand the POC up on **Azure** (Fiserv's primary cloud; CardFree is being integrated into Clover + Commerce Hub). Switch to **AWS** only if the agreed scope touches Finxact/DNA core banking. Rule out **GCP**.

---

## 4. Open questions to resolve in the session

These are the gaps public research could not close — ask directly:

1. **Hosting (critical):** Which cloud actually hosts the **CardFree** platform and the **StoneCastle** deposit platform today? Has either been re-platformed onto Fiserv's Azure/AWS estate post-acquisition, or do they still run on their pre-acquisition infrastructure?
2. **Integration state:** Is CardFree already merged into Clover / Commerce Hub, or running standalone? (Determines whether we assess it in the Commerce Hub Azure environment or its own accounts.)
3. **Account sprawl:** How many of these platforms live in dedicated accounts/subscriptions vs. shared Fiserv estate?
4. **Bridgeport:** Confirm the ATM/Cash/MoneyPass JV is **out of scope** (divested, not assessed).
5. **Recovery targets:** What RTO/RPO matters for the target workload? (Handled in workshop per the form, but pre-stage it.)

---

## 5. Environment Scoping Form — session worksheet

Fill live with the client. The form connects us read-only; fill what's known, tighten the rest in the workshop. *(Source: Gambit Environment Scoping Form.)*

### 5.1 Team & points of contact
*Who owns the environment, and who to loop in for access + technical kickoff.*

| Name | Role | Email | Area owned |
|------|------|-------|-----------|
| _e.g._ Jordan Lee | Platform / SRE lead | jordan@company.com | AWS + Kubernetes |
| | | | |

> Ask: who owns the **CardFree** and **StoneCastle** platforms post-integration? Who owns the **Azure** payments estate and the **AWS/Finxact** estate?

### 5.2 Cloud accounts & subscriptions
*Scope the environment, not one app — include the accounts critical systems actually live in.*

| Provider | Account / Sub / Project ID | Name / Purpose | Region(s) | Env |
|----------|---------------------------|----------------|-----------|-----|
| _e.g._ AWS | 1234-5678-9012 | prod-core | us-east-1, eu-west-1 | Prod |
| Azure | | _payments / Commerce Hub_ | | |
| AWS | | _Finxact / DNA core_ | | |

> Roughly how many accounts / subscriptions / projects exist org-wide? `__________`
> **Prioritize Azure** (primary) and **AWS** (core banking). Skip GCP unless they surface a hosting use we didn't find.

### 5.3 Backup & data-protection platforms
*Especially anything not cloud-native (third-party / on-prem).*

| Platform / Tool | What it protects | Cloud-native or external? |
|-----------------|------------------|---------------------------|
| _e.g._ Cohesity / Veeam / AWS Backup | databases, VMs | External |
| | | |

> Ties to **SC-4**. Ask specifically what protects the CardFree / StoneCastle data stores.

### 5.4 Kubernetes & container platforms *(optional)*
*Managed K8s — EKS / AKS / GKE.*

| Cluster name | Platform | Version | ~Nodes | Namespaces of interest |
|--------------|----------|---------|--------|------------------------|
| _e.g._ prod-east | EKS | 1.29 | 40 | payments, identity |
| | | | | |

> Expect **AKS** in the Azure payments estate; **EKS** around Finxact/DNA on AWS.

### 5.5 How we connect
*One read-only, cross-account role per cloud — metadata only, no agents, no writes. Gambit sends the exact role + policy template.*

- Who owns provisioning this role? `__________`
- Target date to have it in place? `__________`

> Ties to **SC-1** and **SC-7**. One role per cloud we end up scoping (Azure and/or AWS).

---

## 6. Next steps

1. Run the kickoff workshop; complete §5 and answer §4.
2. Confirm target platform(s) + hosting cloud → lock the POC environment (§3 SC-5).
3. Gambit issues the read-only role/policy template per scoped cloud.
4. Client provisions the role by the agreed date; Gambit validates access (SC-1).
5. Produce inventory + backup/recovery posture (SC-3, SC-4); agree recovery targets (SC-6).
