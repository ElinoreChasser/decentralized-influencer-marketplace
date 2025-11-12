;; Campaign Manager Contract
;; Manages influencer marketing campaigns, brand-influencer matching, and deliverable tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-campaign-closed (err u105))
(define-constant err-already-applied (err u106))
(define-constant err-not-participant (err u107))
(define-constant err-invalid-status (err u108))

;; Data Variables
(define-data-var campaign-count uint u0)
(define-data-var application-count uint u0)
(define-data-var deliverable-count uint u0)

;; Data Maps
;; Campaign registry
(define-map campaigns
    uint
    {
        brand: principal,
        title: (string-utf8 100),
        description: (string-utf8 500),
        category: (string-ascii 50),
        budget: uint,
        target-reach: uint,
        min-followers: uint,
        campaign-status: (string-ascii 20),
        start-date: uint,
        end-date: uint,
        created-at: uint,
        is-active: bool,
        total-applications: uint,
        selected-influencers: uint
    }
)

;; Campaign requirements and deliverables
(define-map campaign-requirements
    uint
    {
        content-type: (string-ascii 50),
        platform: (string-ascii 50),
        post-count: uint,
        hashtags: (string-utf8 200),
        mention-required: bool,
        link-required: bool,
        additional-notes: (string-utf8 300)
    }
)

;; Influencer applications
(define-map applications
    uint
    {
        campaign-id: uint,
        influencer: principal,
        proposal: (string-utf8 500),
        follower-count: uint,
        engagement-rate: uint,
        past-campaigns: uint,
        proposed-rate: uint,
        status: (string-ascii 20),
        applied-at: uint
    }
)

;; Campaign participants (accepted influencers)
(define-map campaign-participants
    {campaign-id: uint, influencer: principal}
    {
        accepted-at: uint,
        agreed-payment: uint,
        deliverables-completed: uint,
        total-deliverables: uint,
        performance-score: uint,
        is-active: bool
    }
)

;; Deliverables submitted by influencers
(define-map deliverables
    uint
    {
        campaign-id: uint,
        influencer: principal,
        content-url: (string-ascii 200),
        platform: (string-ascii 50),
        engagement-count: uint,
        reach-count: uint,
        submitted-at: uint,
        approved: bool,
        approval-date: uint
    }
)

;; Campaign metrics
(define-map campaign-metrics
    uint
    {
        total-reach: uint,
        total-engagement: uint,
        total-spent: uint,
        completion-rate: uint,
        avg-engagement-rate: uint
    }
)

;; Influencer profiles
(define-map influencer-profiles
    principal
    {
        name: (string-utf8 100),
        bio: (string-utf8 300),
        niche: (string-ascii 50),
        primary-platform: (string-ascii 50),
        total-campaigns: uint,
        avg-rating: uint,
        is-verified: bool
    }
)

;; Read-only functions
(define-read-only (get-campaign (campaign-id uint))
    (ok (map-get? campaigns campaign-id))
)

(define-read-only (get-campaign-requirements (campaign-id uint))
    (ok (map-get? campaign-requirements campaign-id))
)

(define-read-only (get-application (application-id uint))
    (ok (map-get? applications application-id))
)

(define-read-only (get-participant (campaign-id uint) (influencer principal))
    (ok (map-get? campaign-participants {campaign-id: campaign-id, influencer: influencer}))
)

(define-read-only (get-deliverable (deliverable-id uint))
    (ok (map-get? deliverables deliverable-id))
)

(define-read-only (get-campaign-metrics (campaign-id uint))
    (ok (map-get? campaign-metrics campaign-id))
)

(define-read-only (get-influencer-profile (influencer principal))
    (ok (map-get? influencer-profiles influencer))
)

(define-read-only (get-campaign-count)
    (ok (var-get campaign-count))
)

(define-read-only (get-application-count)
    (ok (var-get application-count))
)

(define-read-only (is-campaign-active (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign-data (ok (get is-active campaign-data))
        (ok false)
    )
)

;; Public functions
;; Create influencer profile
(define-public (create-profile
    (name (string-utf8 100))
    (bio (string-utf8 300))
    (niche (string-ascii 50))
    (primary-platform (string-ascii 50))
)
    (let (
        (influencer tx-sender)
    )
    
    (asserts! (is-none (map-get? influencer-profiles influencer)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (map-set influencer-profiles influencer {
        name: name,
        bio: bio,
        niche: niche,
        primary-platform: primary-platform,
        total-campaigns: u0,
        avg-rating: u0,
        is-verified: false
    })
    
    (ok true))
)

;; Create a new campaign
(define-public (create-campaign
    (title (string-utf8 100))
    (description (string-utf8 500))
    (category (string-ascii 50))
    (budget uint)
    (target-reach uint)
    (min-followers uint)
    (end-date uint)
)
    (let (
        (campaign-id (+ (var-get campaign-count) u1))
        (brand tx-sender)
    )
    
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> budget u0) err-invalid-input)
    (asserts! (> end-date stacks-block-height) err-invalid-input)
    
    (map-set campaigns campaign-id {
        brand: brand,
        title: title,
        description: description,
        category: category,
        budget: budget,
        target-reach: target-reach,
        min-followers: min-followers,
        campaign-status: "open",
        start-date: stacks-block-height,
        end-date: end-date,
        created-at: stacks-block-height,
        is-active: true,
        total-applications: u0,
        selected-influencers: u0
    })
    
    (map-set campaign-metrics campaign-id {
        total-reach: u0,
        total-engagement: u0,
        total-spent: u0,
        completion-rate: u0,
        avg-engagement-rate: u0
    })
    
    (var-set campaign-count campaign-id)
    (ok campaign-id))
)

;; Add campaign requirements
(define-public (add-requirements
    (campaign-id uint)
    (content-type (string-ascii 50))
    (platform (string-ascii 50))
    (post-count uint)
    (hashtags (string-utf8 200))
    (mention-required bool)
    (link-required bool)
    (additional-notes (string-utf8 300))
)
    (let (
        (campaign-data (unwrap! (map-get? campaigns campaign-id) err-not-found))
    )
    
    (asserts! (is-eq tx-sender (get brand campaign-data)) err-unauthorized)
    (asserts! (> post-count u0) err-invalid-input)
    
    (map-set campaign-requirements campaign-id {
        content-type: content-type,
        platform: platform,
        post-count: post-count,
        hashtags: hashtags,
        mention-required: mention-required,
        link-required: link-required,
        additional-notes: additional-notes
    })
    
    (ok true))
)

;; Apply to a campaign
(define-public (apply-to-campaign
    (campaign-id uint)
    (proposal (string-utf8 500))
    (follower-count uint)
    (engagement-rate uint)
    (past-campaigns uint)
    (proposed-rate uint)
)
    (let (
        (campaign-data (unwrap! (map-get? campaigns campaign-id) err-not-found))
        (application-id (+ (var-get application-count) u1))
        (influencer tx-sender)
    )
    
    (asserts! (get is-active campaign-data) err-campaign-closed)
    (asserts! (>= follower-count (get min-followers campaign-data)) err-invalid-input)
    (asserts! (> (len proposal) u0) err-invalid-input)
    
    (map-set applications application-id {
        campaign-id: campaign-id,
        influencer: influencer,
        proposal: proposal,
        follower-count: follower-count,
        engagement-rate: engagement-rate,
        past-campaigns: past-campaigns,
        proposed-rate: proposed-rate,
        status: "pending",
        applied-at: stacks-block-height
    })
    
    (map-set campaigns campaign-id (merge campaign-data {
        total-applications: (+ (get total-applications campaign-data) u1)
    }))
    
    (var-set application-count application-id)
    (ok application-id))
)

;; Accept influencer application
(define-public (accept-application
    (application-id uint)
    (agreed-payment uint)
    (total-deliverables uint)
)
    (let (
        (application-data (unwrap! (map-get? applications application-id) err-not-found))
        (campaign-data (unwrap! (map-get? campaigns (get campaign-id application-data)) err-not-found))
    )
    
    (asserts! (is-eq tx-sender (get brand campaign-data)) err-unauthorized)
    (asserts! (is-eq (get status application-data) "pending") err-invalid-status)
    
    (map-set applications application-id (merge application-data {
        status: "accepted"
    }))
    
    (map-set campaign-participants 
        {campaign-id: (get campaign-id application-data), influencer: (get influencer application-data)}
        {
            accepted-at: stacks-block-height,
            agreed-payment: agreed-payment,
            deliverables-completed: u0,
            total-deliverables: total-deliverables,
            performance-score: u0,
            is-active: true
        }
    )
    
    (map-set campaigns (get campaign-id application-data) (merge campaign-data {
        selected-influencers: (+ (get selected-influencers campaign-data) u1)
    }))
    
    (ok true))
)

;; Submit deliverable
(define-public (submit-deliverable
    (campaign-id uint)
    (content-url (string-ascii 200))
    (platform (string-ascii 50))
    (engagement-count uint)
    (reach-count uint)
)
    (let (
        (influencer tx-sender)
        (participant-data (unwrap! (map-get? campaign-participants {campaign-id: campaign-id, influencer: influencer}) err-not-participant))
        (deliverable-id (+ (var-get deliverable-count) u1))
    )
    
    (asserts! (get is-active participant-data) err-unauthorized)
    (asserts! (> (len content-url) u0) err-invalid-input)
    
    (map-set deliverables deliverable-id {
        campaign-id: campaign-id,
        influencer: influencer,
        content-url: content-url,
        platform: platform,
        engagement-count: engagement-count,
        reach-count: reach-count,
        submitted-at: stacks-block-height,
        approved: false,
        approval-date: u0
    })
    
    (var-set deliverable-count deliverable-id)
    (ok deliverable-id))
)

;; Approve deliverable
(define-public (approve-deliverable (deliverable-id uint))
    (let (
        (deliverable-data (unwrap! (map-get? deliverables deliverable-id) err-not-found))
        (campaign-data (unwrap! (map-get? campaigns (get campaign-id deliverable-data)) err-not-found))
        (participant-data (unwrap! (map-get? campaign-participants 
            {campaign-id: (get campaign-id deliverable-data), influencer: (get influencer deliverable-data)}) 
            err-not-found))
        (metrics (unwrap! (map-get? campaign-metrics (get campaign-id deliverable-data)) err-not-found))
    )
    
    (asserts! (is-eq tx-sender (get brand campaign-data)) err-unauthorized)
    (asserts! (not (get approved deliverable-data)) err-invalid-status)
    
    (map-set deliverables deliverable-id (merge deliverable-data {
        approved: true,
        approval-date: stacks-block-height
    }))
    
    (map-set campaign-participants 
        {campaign-id: (get campaign-id deliverable-data), influencer: (get influencer deliverable-data)}
        (merge participant-data {
            deliverables-completed: (+ (get deliverables-completed participant-data) u1)
        })
    )
    
    (map-set campaign-metrics (get campaign-id deliverable-data) (merge metrics {
        total-reach: (+ (get total-reach metrics) (get reach-count deliverable-data)),
        total-engagement: (+ (get total-engagement metrics) (get engagement-count deliverable-data))
    }))
    
    (ok true))
)

;; Update campaign status
(define-public (update-campaign-status
    (campaign-id uint)
    (new-status (string-ascii 20))
)
    (let (
        (campaign-data (unwrap! (map-get? campaigns campaign-id) err-not-found))
    )
    
    (asserts! (is-eq tx-sender (get brand campaign-data)) err-unauthorized)
    
    (map-set campaigns campaign-id (merge campaign-data {
        campaign-status: new-status,
        is-active: (if (is-eq new-status "closed") false true)
    }))
    
    (ok true))
)

;; Verify influencer (admin function)
(define-public (verify-influencer (influencer principal))
    (let (
        (profile (unwrap! (map-get? influencer-profiles influencer) err-not-found))
    )
    
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set influencer-profiles influencer (merge profile {
        is-verified: true
    }))
    
    (ok true))
)

