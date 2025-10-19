;; title: response-coordination
;; version: 1.0.0
;; summary: Response Coordination Contract
;; description: Coordinates community response activities during disasters including volunteer dispatch, resource distribution, and communication relay. Maintains emergency contact networks and tracks recovery progress.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-params (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-already-registered (err u204))
(define-constant err-inactive-volunteer (err u205))
(define-constant err-mission-complete (err u206))
(define-constant err-invalid-status (err u207))

;; Status constants
(define-constant status-active u1)
(define-constant status-inactive u2)
(define-constant status-deployed u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Skill constants
(define-constant skill-medical u1)
(define-constant skill-rescue u2)
(define-constant skill-logistics u3)
(define-constant skill-communication u4)
(define-constant skill-construction u5)
(define-constant skill-counseling u6)

;; Priority constants
(define-constant priority-critical u1)
(define-constant priority-high u2)
(define-constant priority-medium u3)
(define-constant priority-low u4)

;; data vars
(define-data-var next-volunteer-id uint u1)
(define-data-var next-mission-id uint u1)
(define-data-var next-contact-id uint u1)
(define-data-var total-volunteers uint u0)
(define-data-var total-missions uint u0)
(define-data-var active-emergency bool false)
(define-data-var emergency-level uint u0)

;; data maps
(define-map volunteers
  { volunteer-id: uint }
  {
    principal: principal,
    name: (string-ascii 64),
    skills: (list 10 uint),
    availability: bool,
    location: (string-ascii 128),
    contact-info: (string-ascii 128),
    certifications: (string-ascii 256),
    registration-block: uint,
    status: uint,
    missions-completed: uint
  }
)

(define-map emergency-missions
  { mission-id: uint }
  {
    title: (string-ascii 128),
    description: (string-ascii 512),
    required-skills: (list 5 uint),
    assigned-volunteers: (list 20 uint),
    location: (string-ascii 128),
    priority: uint,
    created-by: principal,
    created-at: uint,
    deadline: uint,
    status: uint,
    completion-report: (string-ascii 512)
  }
)

(define-map volunteer-assignments
  { volunteer-id: uint, mission-id: uint }
  {
    assigned-at: uint,
    status: uint,
    notes: (string-ascii 256)
  }
)

(define-map emergency-contacts
  { contact-id: uint }
  {
    name: (string-ascii 64),
    role: (string-ascii 64),
    primary-contact: (string-ascii 128),
    backup-contact: (string-ascii 128),
    organization: (string-ascii 128),
    specialization: (string-ascii 128),
    status: uint,
    added-by: principal,
    added-at: uint
  }
)

(define-map recovery-progress
  { area-id: uint }
  {
    area-name: (string-ascii 128),
    damage-assessment: uint,
    recovery-percentage: uint,
    resources-needed: (string-ascii 512),
    volunteers-assigned: uint,
    last-updated: uint,
    updated-by: principal,
    status: uint
  }
)

(define-map coordinators
  { coordinator: principal }
  { authorized: bool, authorized-at: uint, specialization: (string-ascii 64) }
)

(define-data-var next-area-id uint u1)

;; public functions

;; Register as a volunteer
(define-public (register-volunteer (name (string-ascii 64)) (skills (list 10 uint)) (location (string-ascii 128)) (contact-info (string-ascii 128)) (certifications (string-ascii 256)))
  (let
    (
      (volunteer-id (var-get next-volunteer-id))
    )
    (asserts! (> (len name) u0) err-invalid-params)
    (asserts! (> (len contact-info) u0) err-invalid-params)
    
    (map-set volunteers
      { volunteer-id: volunteer-id }
      {
        principal: tx-sender,
        name: name,
        skills: skills,
        availability: true,
        location: location,
        contact-info: contact-info,
        certifications: certifications,
        registration-block: stacks-block-height,
        status: status-active,
        missions-completed: u0
      }
    )
    
    (var-set next-volunteer-id (+ volunteer-id u1))
    (var-set total-volunteers (+ (var-get total-volunteers) u1))
    
    (ok volunteer-id)
  )
)

;; Create emergency mission
(define-public (create-mission (title (string-ascii 128)) (description (string-ascii 512)) (required-skills (list 5 uint)) (location (string-ascii 128)) (priority uint) (deadline uint))
  (let
    (
      (mission-id (var-get next-mission-id))
    )
    (asserts! (is-authorized-coordinator tx-sender) err-unauthorized)
    (asserts! (> (len title) u0) err-invalid-params)
    (asserts! (<= priority u4) err-invalid-params)
    (asserts! (> deadline stacks-block-height) err-invalid-params)
    
    (map-set emergency-missions
      { mission-id: mission-id }
      {
        title: title,
        description: description,
        required-skills: required-skills,
        assigned-volunteers: (list),
        location: location,
        priority: priority,
        created-by: tx-sender,
        created-at: stacks-block-height,
        deadline: deadline,
        status: status-active,
        completion-report: ""
      }
    )
    
    (var-set next-mission-id (+ mission-id u1))
    (var-set total-missions (+ (var-get total-missions) u1))
    
    (ok mission-id)
  )
)

;; Assign volunteer to mission
(define-public (assign-volunteer (volunteer-id uint) (mission-id uint) (notes (string-ascii 256)))
  (let
    (
      (volunteer (unwrap! (map-get? volunteers { volunteer-id: volunteer-id }) err-not-found))
      (mission (unwrap! (map-get? emergency-missions { mission-id: mission-id }) err-not-found))
    )
    (asserts! (is-authorized-coordinator tx-sender) err-unauthorized)
    (asserts! (get availability volunteer) err-inactive-volunteer)
    (asserts! (is-eq (get status mission) status-active) err-mission-complete)
    
    ;; Create assignment record
    (map-set volunteer-assignments
      { volunteer-id: volunteer-id, mission-id: mission-id }
      {
        assigned-at: stacks-block-height,
        status: status-active,
        notes: notes
      }
    )
    
    ;; Update volunteer status to deployed
    (map-set volunteers
      { volunteer-id: volunteer-id }
      (merge volunteer { status: status-deployed, availability: false })
    )
    
    (ok true)
  )
)

;; Complete mission
(define-public (complete-mission (mission-id uint) (completion-report (string-ascii 512)))
  (let
    (
      (mission (unwrap! (map-get? emergency-missions { mission-id: mission-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get created-by mission)) (is-authorized-coordinator tx-sender)) err-unauthorized)
    (asserts! (is-eq (get status mission) status-active) err-mission-complete)
    
    (map-set emergency-missions
      { mission-id: mission-id }
      (merge mission { status: status-completed, completion-report: completion-report })
    )
    
    (ok true)
  )
)

;; Add emergency contact
(define-public (add-emergency-contact (name (string-ascii 64)) (role (string-ascii 64)) (primary-contact (string-ascii 128)) (backup-contact (string-ascii 128)) (organization (string-ascii 128)) (specialization (string-ascii 128)))
  (let
    (
      (contact-id (var-get next-contact-id))
    )
    (asserts! (is-authorized-coordinator tx-sender) err-unauthorized)
    (asserts! (> (len name) u0) err-invalid-params)
    (asserts! (> (len primary-contact) u0) err-invalid-params)
    
    (map-set emergency-contacts
      { contact-id: contact-id }
      {
        name: name,
        role: role,
        primary-contact: primary-contact,
        backup-contact: backup-contact,
        organization: organization,
        specialization: specialization,
        status: status-active,
        added-by: tx-sender,
        added-at: stacks-block-height
      }
    )
    
    (var-set next-contact-id (+ contact-id u1))
    
    (ok contact-id)
  )
)

;; Update recovery progress
(define-public (update-recovery-progress (area-id uint) (damage-assessment uint) (recovery-percentage uint) (resources-needed (string-ascii 512)) (volunteers-assigned uint))
  (let
    (
      (existing-progress (map-get? recovery-progress { area-id: area-id }))
    )
    (asserts! (is-authorized-coordinator tx-sender) err-unauthorized)
    (asserts! (<= recovery-percentage u100) err-invalid-params)
    (asserts! (<= damage-assessment u10) err-invalid-params)
    
    (map-set recovery-progress
      { area-id: area-id }
      {
        area-name: (default-to "" (get area-name existing-progress)),
        damage-assessment: damage-assessment,
        recovery-percentage: recovery-percentage,
        resources-needed: resources-needed,
        volunteers-assigned: volunteers-assigned,
        last-updated: stacks-block-height,
        updated-by: tx-sender,
        status: status-active
      }
    )
    
    (if (is-none existing-progress)
        (var-set next-area-id (+ (var-get next-area-id) u1))
        true
    )
    
    (ok true)
  )
)

;; Authorize coordinator
(define-public (authorize-coordinator (coordinator principal) (specialization (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set coordinators
      { coordinator: coordinator }
      { authorized: true, authorized-at: stacks-block-height, specialization: specialization }
    )
    (ok true)
  )
)

;; Toggle emergency status
(define-public (toggle-emergency (level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= level u5) err-invalid-params)
    (var-set active-emergency (not (var-get active-emergency)))
    (var-set emergency-level level)
    (ok (var-get active-emergency))
  )
)

;; Update volunteer availability
(define-public (update-volunteer-availability (volunteer-id uint) (available bool))
  (let
    (
      (volunteer (unwrap! (map-get? volunteers { volunteer-id: volunteer-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get principal volunteer)) err-unauthorized)
    
    (map-set volunteers
      { volunteer-id: volunteer-id }
      (merge volunteer { availability: available })
    )
    
    (ok true)
  )
)

;; read only functions

;; Get volunteer details
(define-read-only (get-volunteer (volunteer-id uint))
  (map-get? volunteers { volunteer-id: volunteer-id })
)

;; Get mission details
(define-read-only (get-mission (mission-id uint))
  (map-get? emergency-missions { mission-id: mission-id })
)

;; Get emergency contact
(define-read-only (get-emergency-contact (contact-id uint))
  (map-get? emergency-contacts { contact-id: contact-id })
)

;; Get recovery progress
(define-read-only (get-recovery-progress (area-id uint))
  (map-get? recovery-progress { area-id: area-id })
)

;; Check if coordinator is authorized
(define-read-only (is-authorized-coordinator (coordinator principal))
  (default-to false (get authorized (map-get? coordinators { coordinator: coordinator })))
)

;; Get volunteer assignment
(define-read-only (get-volunteer-assignment (volunteer-id uint) (mission-id uint))
  (map-get? volunteer-assignments { volunteer-id: volunteer-id, mission-id: mission-id })
)

;; Get emergency status
(define-read-only (get-emergency-status)
  { active: (var-get active-emergency), level: (var-get emergency-level) }
)

;; Get total volunteers
(define-read-only (get-total-volunteers)
  (var-get total-volunteers)
)

;; Get total missions
(define-read-only (get-total-missions)
  (var-get total-missions)
)

;; Get available volunteers by skill
(define-read-only (get-available-volunteers-by-skill (skill uint))
  (let
    (
      (current-id (var-get next-volunteer-id))
    )
    (fold check-volunteer-skill (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) { target-skill: skill, count: u0 })
  )
)

;; Get missions by priority
(define-read-only (get-missions-by-priority (priority uint))
  (let
    (
      (current-id (var-get next-mission-id))
    )
    (fold check-mission-priority (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) { target-priority: priority, count: u0 })
  )
)

;; private functions

;; Helper to check volunteer skills
(define-private (check-volunteer-skill (id uint) (acc { target-skill: uint, count: uint }))
  (match (map-get? volunteers { volunteer-id: id })
    volunteer
    (if (and 
          (get availability volunteer)
          (is-some (index-of (get skills volunteer) (get target-skill acc)))
        )
        { target-skill: (get target-skill acc), count: (+ (get count acc) u1) }
        acc
    )
    acc
  )
)

;; Helper to check mission priority
(define-private (check-mission-priority (id uint) (acc { target-priority: uint, count: uint }))
  (match (map-get? emergency-missions { mission-id: id })
    mission
    (if (and 
          (is-eq (get priority mission) (get target-priority acc))
          (is-eq (get status mission) status-active)
        )
        { target-priority: (get target-priority acc), count: (+ (get count acc) u1) }
        acc
    )
    acc
  )
)

