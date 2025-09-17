;; learning-modules.clar - Learning Module Management Contract
;; Manages educational modules, progress tracking, and completion verification

;; =============================================================================
;; CONSTANTS
;; =============================================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-MODULE-NOT-FOUND (err u201))
(define-constant ERR-INVALID-MODULE-DATA (err u202))
(define-constant ERR-ALREADY-COMPLETED (err u203))
(define-constant ERR-PREREQUISITES-NOT-MET (err u204))
(define-constant ERR-MODULE-INACTIVE (err u205))
(define-constant ERR-INVALID-PROGRESS (err u206))
(define-constant ERR-STUDENT-NOT-ENROLLED (err u207))
(define-constant ERR-ALREADY-ENROLLED (err u208))
(define-constant ERR-INVALID-SCORE (err u209))
(define-constant ERR-NOT-INSTRUCTOR (err u210))

;; Module difficulty levels
(define-constant DIFFICULTY-BEGINNER u1)
(define-constant DIFFICULTY-INTERMEDIATE u2)
(define-constant DIFFICULTY-ADVANCED u3)
(define-constant DIFFICULTY-EXPERT u4)

;; Completion status constants
(define-constant STATUS-NOT-STARTED u0)
(define-constant STATUS-IN-PROGRESS u1)
(define-constant STATUS-COMPLETED u2)
(define-constant STATUS-FAILED u3)

;; Minimum passing score (out of 100)
(define-constant MIN-PASSING-SCORE u70)

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

(define-data-var next-module-id uint u1)
(define-data-var total-modules uint u0)
(define-data-var total-students uint u0)
(define-data-var contract-initialized bool false)

;; =============================================================================
;; DATA MAPS
;; =============================================================================

;; Learning modules with their metadata and requirements
(define-map learning-modules
    uint ;; module-id
    {
        title: (string-utf8 256),
        description: (string-utf8 1024),
        instructor: principal,
        difficulty: uint,
        duration-hours: uint,
        prerequisites: (list 10 uint),
        reward-amount: uint,
        is-active: bool,
        created-at: uint,
        total-enrollments: uint,
        total-completions: uint
    }
)

;; Student progress tracking for each module
(define-map student-progress
    { student: principal, module-id: uint }
    {
        status: uint,
        progress-percentage: uint,
        score: uint,
        started-at: uint,
        completed-at: uint,
        attempts: uint,
        time-spent-minutes: uint
    }
)

;; Student enrollments in modules
(define-map student-enrollments
    { student: principal, module-id: uint }
    {
        enrolled-at: uint,
        instructor: principal,
        is-active: bool
    }
)

;; Instructor authorizations
(define-map authorized-instructors principal bool)

;; Module completion certificates
(define-map completion-certificates
    { student: principal, module-id: uint }
    {
        completion-date: uint,
        final-score: uint,
        instructor: principal,
        certificate-hash: (buff 32)
    }
)

;; Student achievements and statistics
(define-map student-achievements
    principal
    {
        modules-completed: uint,
        total-score-points: uint,
        average-score: uint,
        learning-streak: uint,
        last-activity: uint,
        certificates-earned: uint
    }
)

;; Module analytics and performance metrics
(define-map module-analytics
    uint ;; module-id
    {
        average-completion-time: uint,
        average-score: uint,
        completion-rate: uint,
        difficulty-rating: uint,
        student-feedback-score: uint
    }
)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

(define-private (is-valid-difficulty (difficulty uint))
    (and (>= difficulty DIFFICULTY-BEGINNER) (<= difficulty DIFFICULTY-EXPERT))
)

(define-private (is-valid-score (score uint))
    (and (>= score u0) (<= score u100))
)

(define-private (calculate-average (total uint) (count uint))
    (if (> count u0)
        (/ total count)
        u0
    )
)

(define-private (check-prerequisites (student principal) (prerequisites (list 10 uint)))
    (let (
        (completed-modules (get-completed-modules-list student))
    )
        (if (is-eq (len prerequisites) u0)
            true
            (fold check-prerequisite-completion prerequisites true)
        )
    )
)

(define-private (check-prerequisite-completion (prereq-id uint) (acc bool))
    (if (not acc)
        false
        (let (
            (progress-data (map-get? student-progress { student: tx-sender, module-id: prereq-id }))
        )
            (match progress-data
                some-progress (is-eq (get status some-progress) STATUS-COMPLETED)
                false
            )
        )
    )
)

(define-private (get-completed-modules-list (student principal))
    ;; This would return a list of completed module IDs
    ;; Simplified implementation for this example
    (list)
)

(define-private (update-student-achievements (student principal) (module-id uint) (score uint))
    (let (
        (current-achievements (default-to
            {
                modules-completed: u0,
                total-score-points: u0,
                average-score: u0,
                learning-streak: u0,
                last-activity: u0,
                certificates-earned: u0
            }
            (map-get? student-achievements student)
        ))
        (new-modules-completed (+ (get modules-completed current-achievements) u1))
        (new-total-points (+ (get total-score-points current-achievements) score))
    )
        (map-set student-achievements student
            (merge current-achievements {
                modules-completed: new-modules-completed,
                total-score-points: new-total-points,
                average-score: (calculate-average new-total-points new-modules-completed),
                last-activity: burn-block-height,
                certificates-earned: (+ (get certificates-earned current-achievements) u1)
            })
        )
    )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

(define-read-only (get-module-info (module-id uint))
    (map-get? learning-modules module-id)
)

(define-read-only (get-student-progress (student principal) (module-id uint))
    (map-get? student-progress { student: student, module-id: module-id })
)

(define-read-only (get-student-enrollment (student principal) (module-id uint))
    (map-get? student-enrollments { student: student, module-id: module-id })
)

(define-read-only (is-instructor (account principal))
    (default-to false (map-get? authorized-instructors account))
)

(define-read-only (get-completion-certificate (student principal) (module-id uint))
    (map-get? completion-certificates { student: student, module-id: module-id })
)

(define-read-only (get-student-achievements (student principal))
    (map-get? student-achievements student)
)

(define-read-only (get-module-analytics (module-id uint))
    (map-get? module-analytics module-id)
)

(define-read-only (get-total-modules)
    (var-get total-modules)
)

(define-read-only (get-next-module-id)
    (var-get next-module-id)
)

;; =============================================================================
;; PUBLIC FUNCTIONS - MODULE MANAGEMENT
;; =============================================================================

(define-public (initialize-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (not (var-get contract-initialized)) ERR-UNAUTHORIZED)
        (var-set contract-initialized true)
        (map-set authorized-instructors CONTRACT-OWNER true)
        (print { event: "learning-modules-initialized", owner: CONTRACT-OWNER })
        (ok true)
    )
)

(define-public (authorize-instructor (instructor principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (map-set authorized-instructors instructor true)
        (print { event: "instructor-authorized", instructor: instructor })
        (ok true)
    )
)

(define-public (create-module (title (string-utf8 256)) (description (string-utf8 1024)) (difficulty uint) (duration-hours uint) (prerequisites (list 10 uint)) (reward-amount uint))
    (let (
        (module-id (var-get next-module-id))
    )
        (asserts! (is-instructor tx-sender) ERR-NOT-INSTRUCTOR)
        (asserts! (> (len title) u0) ERR-INVALID-MODULE-DATA)
        (asserts! (is-valid-difficulty difficulty) ERR-INVALID-MODULE-DATA)
        (asserts! (> duration-hours u0) ERR-INVALID-MODULE-DATA)
        (map-set learning-modules module-id {
            title: title,
            description: description,
            instructor: tx-sender,
            difficulty: difficulty,
            duration-hours: duration-hours,
            prerequisites: prerequisites,
            reward-amount: reward-amount,
            is-active: true,
            created-at: burn-block-height,
            total-enrollments: u0,
            total-completions: u0
        })
        (var-set next-module-id (+ module-id u1))
        (var-set total-modules (+ (var-get total-modules) u1))
        (print {
            event: "module-created",
            module-id: module-id,
            title: title,
            instructor: tx-sender,
            difficulty: difficulty
        })
        (ok module-id)
    )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - STUDENT OPERATIONS
;; =============================================================================

(define-public (enroll-in-module (module-id uint))
    (let (
        (module-info (unwrap! (map-get? learning-modules module-id) ERR-MODULE-NOT-FOUND))
        (existing-enrollment (map-get? student-enrollments { student: tx-sender, module-id: module-id }))
    )
        (asserts! (get is-active module-info) ERR-MODULE-INACTIVE)
        (asserts! (is-none existing-enrollment) ERR-ALREADY-ENROLLED)
        (asserts! (check-prerequisites tx-sender (get prerequisites module-info)) ERR-PREREQUISITES-NOT-MET)
        (map-set student-enrollments { student: tx-sender, module-id: module-id } {
            enrolled-at: burn-block-height,
            instructor: (get instructor module-info),
            is-active: true
        })
        (map-set student-progress { student: tx-sender, module-id: module-id } {
            status: STATUS-NOT-STARTED,
            progress-percentage: u0,
            score: u0,
            started-at: u0,
            completed-at: u0,
            attempts: u0,
            time-spent-minutes: u0
        })
        (map-set learning-modules module-id
            (merge module-info { total-enrollments: (+ (get total-enrollments module-info) u1) })
        )
        (print {
            event: "student-enrolled",
            student: tx-sender,
            module-id: module-id,
            module-title: (get title module-info)
        })
        (ok true)
    )
)

(define-public (start-module (module-id uint))
    (let (
        (enrollment (unwrap! (map-get? student-enrollments { student: tx-sender, module-id: module-id }) ERR-STUDENT-NOT-ENROLLED))
        (progress (unwrap! (map-get? student-progress { student: tx-sender, module-id: module-id }) ERR-STUDENT-NOT-ENROLLED))
    )
        (asserts! (get is-active enrollment) ERR-MODULE-INACTIVE)
        (asserts! (is-eq (get status progress) STATUS-NOT-STARTED) ERR-INVALID-PROGRESS)
        (map-set student-progress { student: tx-sender, module-id: module-id }
            (merge progress {
                status: STATUS-IN-PROGRESS,
                started-at: burn-block-height,
                attempts: (+ (get attempts progress) u1)
            })
        )
        (print {
            event: "module-started",
            student: tx-sender,
            module-id: module-id
        })
        (ok true)
    )
)

(define-public (update-progress (module-id uint) (progress-percentage uint) (time-spent-minutes uint))
    (let (
        (enrollment (unwrap! (map-get? student-enrollments { student: tx-sender, module-id: module-id }) ERR-STUDENT-NOT-ENROLLED))
        (current-progress (unwrap! (map-get? student-progress { student: tx-sender, module-id: module-id }) ERR-STUDENT-NOT-ENROLLED))
    )
        (asserts! (get is-active enrollment) ERR-MODULE-INACTIVE)
        (asserts! (is-eq (get status current-progress) STATUS-IN-PROGRESS) ERR-INVALID-PROGRESS)
        (asserts! (and (>= progress-percentage u0) (<= progress-percentage u100)) ERR-INVALID-PROGRESS)
        (map-set student-progress { student: tx-sender, module-id: module-id }
            (merge current-progress {
                progress-percentage: progress-percentage,
                time-spent-minutes: (+ (get time-spent-minutes current-progress) time-spent-minutes)
            })
        )
        (print {
            event: "progress-updated",
            student: tx-sender,
            module-id: module-id,
            progress: progress-percentage
        })
        (ok true)
    )
)

(define-public (complete-module (module-id uint) (final-score uint))
    (let (
        (module-info (unwrap! (map-get? learning-modules module-id) ERR-MODULE-NOT-FOUND))
        (enrollment (unwrap! (map-get? student-enrollments { student: tx-sender, module-id: module-id }) ERR-STUDENT-NOT-ENROLLED))
        (progress (unwrap! (map-get? student-progress { student: tx-sender, module-id: module-id }) ERR-STUDENT-NOT-ENROLLED))
        (completion-time burn-block-height)
        (passed (>= final-score MIN-PASSING-SCORE))
    )
        (asserts! (get is-active enrollment) ERR-MODULE-INACTIVE)
        (asserts! (is-eq (get status progress) STATUS-IN-PROGRESS) ERR-INVALID-PROGRESS)
        (asserts! (is-valid-score final-score) ERR-INVALID-SCORE)
        (asserts! (is-eq (get progress-percentage progress) u100) ERR-INVALID-PROGRESS)
        (map-set student-progress { student: tx-sender, module-id: module-id }
            (merge progress {
                status: (if passed STATUS-COMPLETED STATUS-FAILED),
                score: final-score,
                completed-at: completion-time,
                progress-percentage: u100
            })
        )
        (if passed
            (begin
                (map-set completion-certificates { student: tx-sender, module-id: module-id } {
                    completion-date: completion-time,
                    final-score: final-score,
                    instructor: (get instructor module-info),
                    certificate-hash: (keccak256 (concat (concat (unwrap-panic (to-consensus-buff? tx-sender)) (unwrap-panic (to-consensus-buff? module-id))) (unwrap-panic (to-consensus-buff? completion-time))))
                })
                (update-student-achievements tx-sender module-id final-score)
                (map-set learning-modules module-id
                    (merge module-info { total-completions: (+ (get total-completions module-info) u1) })
                )
            )
            true
        )
        (print {
            event: "module-completion-attempted",
            student: tx-sender,
            module-id: module-id,
            final-score: final-score,
            passed: passed
        })
        (ok passed)
    )
)
