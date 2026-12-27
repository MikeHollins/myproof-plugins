# Policy cookbook

Every example here is checked against MyProof's real policy compiler. Start from the closest one and change only what you need.

A valid example is not a live check. The preview and the assigned list decide the label.

## Rules that must be exact

**Which ID, in `document`.** `expiry` is always `"valid"`. Accept either ID, unless a requirement below works with only one. MyProof refuses a rule that takes one ID when the other could meet it too. The one exception is a business that needs the license itself, such as car rental: add `doc_type_in` with `["2"]`. Copy `accepted_assurance` from this table, in this order:

| ID accepted | `accepted_assurance` |
| --- | --- |
| Driver's license only | `["dl_barcode_front_crosschecked"]` |
| Either ID | `["dl_barcode_front_crosschecked", "passport_issuer_signed"]` |
| The other ID only | Leave the key out |

**Requirements, in `expression`.**

| Requirement | Type | Value | ID |
| --- | --- | --- | --- |
| Minimum age | `age_gte` | `threshold` 1 to 150 | Either |
| Age range, inclusive | `age_between` | `threshold` is the minimum; `allow` holds the maximum as one string | Either |
| License address state | `state_in`, `state_not_in` | Two-letter codes: states, DC and territories | License |
| Country of citizenship | `nationality_in`, `nationality_not_in` | Three-letter ISO codes | The other ID |
| Issuing country | `issuing_authority_in`, `issuing_authority_not_in` | Three-letter ISO codes | Either |
| Days since the license was issued | `doc_min_age_days` | `threshold` 1 to 36500 | License |
| Sex marker | `sex_required` | `threshold` 1 is M, 2 is F, 9 is X or unspecified | Either |
| The license itself, for car rental and the like | `doc_type_in` | `["2"]` | License |

- Issuing country on a license recognizes fewer countries than on the other ID. The preview reports a code it cannot use.
- Sex marker on a license relies on the App Clip's signed statement that the printed front matches the barcode. MyProof's server checks that statement; it is not part of the proof. Older App Clip versions cannot do it. Tell the person.
- Codes in `allow` are always strings, even numbers.
- An expired ID is always refused. There is no way to accept one, and no requirement to add for it.
- Combine requirements with `{"operator": "all", "args": [...]}` or `"any"`, using 2 to 8 entries. A single requirement stands alone, without an operator.
- Days since issue counts from the issue date on the current card, so a renewed license looks new.
- Name, street address, exact birth date, document number, license class, height and eye color cannot be checked at all.

**Several results.** Use schema version 3 with `results` and `aggregation`.

- 1 to 8 results. Each has a unique lowercase `resultName` that says what it checks, and a `credentialSelector`: 0 for either ID, 1 for the other ID, 2 for a license.
- `mode` is `any`, `all`, `credential_alternatives` (give each alternative its own `group`), or `k_of_n` with a `threshold` of at least 2 and below the number of results.
- Do not send `policyLabel` with version 3.
- Every server normally fits up to four age results. More may not fit in one scan, and the preview says so. For age results, always use `credentialSelector` 0 and accept both IDs. Never limit them to a license to fit more: MyProof refuses that.

## One answer

### 21 or older, either ID

<!-- policy id=either-id-21 expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked", "passport_issuer_signed"]},
  "expression": {"type": "age_gte", "threshold": 21}
}
```

This is the pattern for every rule that only checks age: change the number and keep both IDs.

### 18 or older, either ID

<!-- policy id=either-id-18 expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked", "passport_issuer_signed"]},
  "expression": {"type": "age_gte", "threshold": 18}
}
```

### Aged 18 to 25, either ID

<!-- policy id=either-id-18-to-25 expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked", "passport_issuer_signed"]},
  "expression": {"type": "age_between", "threshold": 18, "allow": ["25"]}
}
```

### Car rental: 25 or older with a driver's license

<!-- policy id=car-rental-25 expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"operator": "all", "args": [{"type": "age_gte", "threshold": 25}, {"type": "doc_type_in", "allow": ["2"]}]}
}
```

Use this only when the business needs the license itself, such as car rental. It doesn't show that the person may drive. Tell them to still check the license at the counter.

### 21 or older with a California, New York or Texas address on the license

<!-- policy id=age-21-address-states expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"operator": "all", "args": [{"type": "age_gte", "threshold": 21}, {"type": "state_in", "allow": ["CA", "NY", "TX"]}]}
}
```

### 21 or older, license address not in a US territory

<!-- policy id=age-21-not-territories expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"operator": "all", "args": [{"type": "age_gte", "threshold": 21}, {"type": "state_not_in", "allow": ["PR", "GU", "VI", "AS", "MP"]}]}
}
```

### US citizen, 18 or older

<!-- policy id=citizenship-us-18 expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid"},
  "expression": {"operator": "all", "args": [{"type": "age_gte", "threshold": 18}, {"type": "nationality_in", "allow": ["USA"]}]}
}
```

This reads the citizenship on the document, not who issued it. Say "an ID that shows US citizenship", never that the ID is a US one. When they ask for the holders of a US ID, use the next rule instead.

### Holder of a US ID that shows citizenship, 18 or older

<!-- policy id=us-id-citizen-18 expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid"},
  "expression": {"operator": "all", "args": [{"type": "age_gte", "threshold": 18}, {"type": "nationality_in", "allow": ["USA"]}, {"type": "issuing_authority_in", "allow": ["USA"]}]}
}
```

Use this when they name the ID by its country, for example "US ID holders only". It checks two facts: the ID shows US citizenship, and it names the US as the issuing country. Say both. Without the issuing country, a rule never proves that the ID is a US one.

### The ID does not show citizenship of a listed country

<!-- policy id=citizenship-excluded expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid"},
  "expression": {"type": "nationality_not_in", "allow": ["IRN", "PRK", "SYR"]}
}
```

### 25 or older and license issued at least a year ago

<!-- policy id=age-25-held-year expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"operator": "all", "args": [{"type": "age_gte", "threshold": 25}, {"type": "doc_min_age_days", "threshold": 365}]}
}
```

### ID issued in the United States

<!-- policy id=issued-us expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked", "passport_issuer_signed"]},
  "expression": {"type": "issuing_authority_in", "allow": ["USA"]}
}
```

### Sex marker on the ID is F

<!-- policy id=sex-female expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked", "passport_issuer_signed"]},
  "expression": {"type": "sex_required", "threshold": 2}
}
```

### 65 or older, or license issued at least five years ago

<!-- policy id=senior-or-long-held expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked", "passport_issuer_signed"]},
  "expression": {"operator": "any", "args": [{"type": "age_gte", "threshold": 65}, {"type": "doc_min_age_days", "threshold": 1825}]}
}
```

The age part works with either ID, so the rule accepts both. Only a license can meet the other part.

## Several answers

### 21 or older by license, or by the other ID

<!-- policy id=either-id-alternatives expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v3",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked", "passport_issuer_signed"]},
  "results": [{"resultName": "license_21", "group": 1, "credentialSelector": 2, "expression": {"operator": "all", "args": [{"type": "doc_type_in", "allow": ["2"]}, {"type": "age_gte", "threshold": 21}]}}, {"resultName": "other_id_21", "group": 2, "credentialSelector": 1, "expression": {"type": "age_gte", "threshold": 21}}],
  "aggregation": {"mode": "credential_alternatives"}
}
```

### Tell me separately: 18 or older, 21 or older, California address

<!-- policy id=three-separate expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v3",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "results": [{"resultName": "age_18", "credentialSelector": 2, "expression": {"type": "age_gte", "threshold": 18}}, {"resultName": "age_21", "credentialSelector": 2, "expression": {"type": "age_gte", "threshold": 21}}, {"resultName": "address_ca", "credentialSelector": 2, "expression": {"type": "state_in", "allow": ["CA"]}}],
  "aggregation": {"mode": "any"}
}
```

### Any two of: 21 or older, license issued at least a year ago, California address

<!-- policy id=two-of-three expect=valid runnable=cv6 -->
```json
{
  "schema": "myproof.verification-policy.v3",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "results": [{"resultName": "age_21", "credentialSelector": 2, "expression": {"type": "age_gte", "threshold": 21}}, {"resultName": "held_1y", "credentialSelector": 2, "expression": {"type": "doc_min_age_days", "threshold": 365}}, {"resultName": "address_ca", "credentialSelector": 2, "expression": {"type": "state_in", "allow": ["CA"]}}],
  "aggregation": {"mode": "k_of_n", "threshold": 2}
}
```

### Seven age thresholds at once (needs the larger proof circuit)

<!-- policy id=seven-ages expect=valid runnable=cv7-only -->
```json
{
  "schema": "myproof.verification-policy.v3",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked", "passport_issuer_signed"]},
  "results": [{"resultName": "age_16", "credentialSelector": 0, "expression": {"type": "age_gte", "threshold": 16}}, {"resultName": "age_18", "credentialSelector": 0, "expression": {"type": "age_gte", "threshold": 18}}, {"resultName": "age_21", "credentialSelector": 0, "expression": {"type": "age_gte", "threshold": 21}}, {"resultName": "age_25", "credentialSelector": 0, "expression": {"type": "age_gte", "threshold": 25}}, {"resultName": "age_30", "credentialSelector": 0, "expression": {"type": "age_gte", "threshold": 30}}, {"resultName": "age_55", "credentialSelector": 0, "expression": {"type": "age_gte", "threshold": 55}}, {"resultName": "age_65", "credentialSelector": 0, "expression": {"type": "age_gte", "threshold": 65}}],
  "aggregation": {"mode": "any"}
}
```

## Refused

### A license alone, for a fact both IDs show

<!-- policy id=license-only-age expect=POLICY_INVALID_PARAMETER runnable=n/a -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"type": "age_gte", "threshold": 21}
}
```

Not possible: accept both IDs. For a business that needs the license itself, use the car rental rule. MyProof refuses a rule that takes one ID when the other could meet it too.

### Has a REAL ID

Not possible: the marker on the card is not cross-checked. Nothing else on a license stands in for it. What a license can show is age, the address state, days since it was issued, the issuing country and the sex marker.

<!-- policy id=real-id expect=POLICY_BLOCKED_CAPABILITY runnable=n/a -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"type": "real_id_required"}
}
```

### Lives in California

Not possible: an ID does not prove where someone lives. Offer the license address state.

<!-- policy id=lives-in-state expect=POLICY_BLOCKED_CAPABILITY runnable=n/a -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"type": "residency_state_in", "allow": ["CA"]}
}
```

### License issued by Texas

Not possible: offer the license address state, or issued in the United States.

<!-- policy id=issued-by-state expect=POLICY_RESERVED_SOURCE_BINDING runnable=n/a -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"type": "issuing_state_in", "allow": ["TX"]}
}
```

### Mobile driver's license

Not possible: there is no accepted source for it.

<!-- policy id=mobile-license expect=POLICY_BLOCKED_CAPABILITY runnable=n/a -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid", "accepted_assurance": ["dl_barcode_front_crosschecked"]},
  "expression": {"type": "doc_type_in", "allow": ["3"]}
}
```

### A mistake to avoid: a license rule without `accepted_assurance`

<!-- policy id=missing-assurance expect=POLICY_UNSATISFIABLE_SOURCE runnable=n/a -->
```json
{
  "schema": "myproof.verification-policy.v2",
  "document": {"expiry": "valid"},
  "expression": {"operator": "all", "args": [{"type": "age_gte", "threshold": 21}, {"type": "state_in", "allow": ["CA"]}]}
}
```
