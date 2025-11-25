;; title: ExplorerAtlas
;; version: 1.0.0
;; summary: Reward system for exploration milestones across open-world games
;; description: Players earn rewards by discovering secrets across multiple worlds,
;; unlocking explorer titles and map skins for comprehensive exploration achievements

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-WORLD-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-DISCOVERED (err u102))
(define-constant ERR-INVALID-WORLD (err u103))
(define-constant ERR-MILESTONE-NOT-REACHED (err u104))
(define-constant ERR-TITLE-NOT-UNLOCKED (err u105))
(define-constant ERR-SKIN-NOT-UNLOCKED (err u106))

;; Roles
(define-constant CONTRACT-OWNER tx-sender)

;; Milestone thresholds
(define-constant BRONZE-EXPLORER-THRESHOLD u10)
(define-constant SILVER-EXPLORER-THRESHOLD u25)
(define-constant GOLD-EXPLORER-THRESHOLD u50)
(define-constant MASTER-EXPLORER-THRESHOLD u100)

;; Title IDs
(define-constant TITLE-BRONZE-EXPLORER u1)
(define-constant TITLE-SILVER-EXPLORER u2)
(define-constant TITLE-GOLD-EXPLORER u3)
(define-constant TITLE-MASTER-EXPLORER u4)

;; Map Skin IDs
(define-constant SKIN-ANCIENT-MAP u1)
(define-constant SKIN-CELESTIAL-MAP u2)
(define-constant SKIN-LEGENDARY-MAP u3)

;; data vars
;;

(define-data-var next-world-id uint u1)
(define-data-var next-secret-id uint u1)

;; data maps
;;

;; World registry - tracks all registered game worlds
(define-map worlds
    uint
    {
        name: (string-ascii 50),
        total-secrets: uint,
        active: bool,
        creator: principal
    }
)

;; Secret locations within worlds
(define-map secrets
    uint
    {
        world-id: uint,
        name: (string-ascii 100),
        difficulty: uint,
        active: bool
    }
)

;; Player exploration progress
(define-map player-stats
    principal
    {
        total-discoveries: uint,
        worlds-completed: uint,
        active-since: uint
    }
)

;; Track which secrets players have discovered (player + secret-id)
(define-map player-discoveries
    {player: principal, secret-id: uint}
    {
        discovered-at: uint,
        world-id: uint
    }
)

;; Track world completion by player
(define-map world-completion
    {player: principal, world-id: uint}
    {
        secrets-found: uint,
        completed: bool,
        completion-date: uint
    }
)

;; Explorer titles earned by players
(define-map player-titles
    {player: principal, title-id: uint}
    {
        earned-at: uint,
        title-name: (string-ascii 30)
    }
)

;; Map skins unlocked by players
(define-map player-skins
    {player: principal, skin-id: uint}
    {
        unlocked-at: uint,
        skin-name: (string-ascii 30)
    }
)

;; Active title for each player
(define-map active-player-title
    principal
    uint
)

;; Active skin for each player
(define-map active-player-skin
    principal
    uint
)

;; public functions
;;

;; Register a new game world (only contract owner)
(define-public (register-world (name (string-ascii 50)))
    (let
        (
            (world-id (var-get next-world-id))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set worlds world-id
            {
                name: name,
                total-secrets: u0,
                active: true,
                creator: tx-sender
            }
        )

        (var-set next-world-id (+ world-id u1))
        (ok world-id)
    )
)

;; Add a secret location to a world (only contract owner)
(define-public (add-secret (world-id uint) (name (string-ascii 100)) (difficulty uint))
    (let
        (
            (secret-id (var-get next-secret-id))
            (world-data (unwrap! (map-get? worlds world-id) ERR-WORLD-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (get active world-data) ERR-INVALID-WORLD)

        ;; Add the secret
        (map-set secrets secret-id
            {
                world-id: world-id,
                name: name,
                difficulty: difficulty,
                active: true
            }
        )

        ;; Update world's total secrets count
        (map-set worlds world-id
            (merge world-data {total-secrets: (+ (get total-secrets world-data) u1)})
        )

        (var-set next-secret-id (+ secret-id u1))
        (ok secret-id)
    )
)

;; Record a secret discovery by a player
(define-public (discover-secret (secret-id uint))
    (let
        (
            (secret-data (unwrap! (map-get? secrets secret-id) ERR-WORLD-NOT-FOUND))
            (world-id (get world-id secret-data))
            (player tx-sender)
            (current-block stacks-block-height)
            (discovery-key {player: player, secret-id: secret-id})
            (world-key {player: player, world-id: world-id})
        )
        ;; Check if already discovered
        (asserts! (is-none (map-get? player-discoveries discovery-key)) ERR-ALREADY-DISCOVERED)
        (asserts! (get active secret-data) ERR-INVALID-WORLD)

        ;; Initialize player stats if first discovery
        (if (is-none (map-get? player-stats player))
            (map-set player-stats player
                {
                    total-discoveries: u0,
                    worlds-completed: u0,
                    active-since: current-block
                }
            )
            true
        )

        ;; Record the discovery
        (map-set player-discoveries discovery-key
            {
                discovered-at: current-block,
                world-id: world-id
            }
        )

        ;; Update player's total discoveries and check titles
        (begin
            (let
                (
                    (player-data (unwrap-panic (map-get? player-stats player)))
                    (new-total (+ (get total-discoveries player-data) u1))
                )
                (map-set player-stats player
                    (merge player-data {total-discoveries: new-total})
                )

                ;; Check and award titles based on milestones
                (unwrap-panic (check-and-award-titles player new-total current-block))
            )

            ;; Update world completion progress
            (update-world-progress player world-id current-block)
        )
    )
)

;; Set active title for player
(define-public (set-active-title (title-id uint))
    (let
        (
            (player tx-sender)
            (title-key {player: player, title-id: title-id})
        )
        (asserts! (is-some (map-get? player-titles title-key)) ERR-TITLE-NOT-UNLOCKED)
        (ok (map-set active-player-title player title-id))
    )
)

;; Set active map skin for player
(define-public (set-active-skin (skin-id uint))
    (let
        (
            (player tx-sender)
            (skin-key {player: player, skin-id: skin-id})
        )
        (asserts! (is-some (map-get? player-skins skin-key)) ERR-SKIN-NOT-UNLOCKED)
        (ok (map-set active-player-skin player skin-id))
    )
)

;; Deactivate a world (only contract owner)
(define-public (deactivate-world (world-id uint))
    (let
        (
            (world-data (unwrap! (map-get? worlds world-id) ERR-WORLD-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set worlds world-id (merge world-data {active: false})))
    )
)

;; read only functions
;;

;; Get world information
(define-read-only (get-world (world-id uint))
    (ok (map-get? worlds world-id))
)

;; Get secret information
(define-read-only (get-secret (secret-id uint))
    (ok (map-get? secrets secret-id))
)

;; Get player statistics
(define-read-only (get-player-stats (player principal))
    (ok (map-get? player-stats player))
)

;; Check if player has discovered a secret
(define-read-only (has-discovered-secret (player principal) (secret-id uint))
    (ok (is-some (map-get? player-discoveries {player: player, secret-id: secret-id})))
)

;; Get player's progress in a world
(define-read-only (get-world-progress (player principal) (world-id uint))
    (ok (map-get? world-completion {player: player, world-id: world-id}))
)

;; Get player's earned titles
(define-read-only (get-player-title (player principal) (title-id uint))
    (ok (map-get? player-titles {player: player, title-id: title-id}))
)

;; Get player's unlocked skins
(define-read-only (get-player-skin (player principal) (skin-id uint))
    (ok (map-get? player-skins {player: player, skin-id: skin-id}))
)

;; Get player's active title
(define-read-only (get-active-title (player principal))
    (ok (map-get? active-player-title player))
)

;; Get player's active skin
(define-read-only (get-active-skin (player principal))
    (ok (map-get? active-player-skin player))
)

;; Get total number of worlds
(define-read-only (get-total-worlds)
    (ok (- (var-get next-world-id) u1))
)

;; Get total number of secrets
(define-read-only (get-total-secrets)
    (ok (- (var-get next-secret-id) u1))
)

;; private functions
;;

;; Update player's progress in a specific world
(define-private (update-world-progress (player principal) (world-id uint) (current-height uint))
    (let
        (
            (world-key {player: player, world-id: world-id})
            (world-data (unwrap! (map-get? worlds world-id) ERR-WORLD-NOT-FOUND))
            (current-progress (default-to
                {secrets-found: u0, completed: false, completion-date: u0}
                (map-get? world-completion world-key)
            ))
            (new-secrets-found (+ (get secrets-found current-progress) u1))
            (total-secrets (get total-secrets world-data))
            (is-completed (is-eq new-secrets-found total-secrets))
        )
        ;; Update world completion status
        (map-set world-completion world-key
            {
                secrets-found: new-secrets-found,
                completed: is-completed,
                completion-date: (if is-completed current-height u0)
            }
        )

        ;; If world is completed, update player's worlds-completed count and award skins
        (if is-completed
            (let
                (
                    (player-data (unwrap-panic (map-get? player-stats player)))
                    (new-worlds-completed (+ (get worlds-completed player-data) u1))
                )
                (map-set player-stats player
                    (merge player-data {worlds-completed: new-worlds-completed})
                )
                ;; Award skins based on worlds completed
                (check-and-award-skins player new-worlds-completed current-height)
            )
            (ok true)
        )
    )
)

;; Check and award titles based on total discoveries
(define-private (check-and-award-titles (player principal) (total-discoveries uint) (current-height uint))
    (begin
        ;; Bronze Explorer
        (if (and
                (>= total-discoveries BRONZE-EXPLORER-THRESHOLD)
                (is-none (map-get? player-titles {player: player, title-id: TITLE-BRONZE-EXPLORER})))
            (map-set player-titles {player: player, title-id: TITLE-BRONZE-EXPLORER}
                {earned-at: current-height, title-name: "Bronze Explorer"})
            false
        )

        ;; Silver Explorer
        (if (and
                (>= total-discoveries SILVER-EXPLORER-THRESHOLD)
                (is-none (map-get? player-titles {player: player, title-id: TITLE-SILVER-EXPLORER})))
            (map-set player-titles {player: player, title-id: TITLE-SILVER-EXPLORER}
                {earned-at: current-height, title-name: "Silver Explorer"})
            false
        )

        ;; Gold Explorer
        (if (and
                (>= total-discoveries GOLD-EXPLORER-THRESHOLD)
                (is-none (map-get? player-titles {player: player, title-id: TITLE-GOLD-EXPLORER})))
            (map-set player-titles {player: player, title-id: TITLE-GOLD-EXPLORER}
                {earned-at: current-height, title-name: "Gold Explorer"})
            false
        )

        ;; Master Explorer
        (if (and
                (>= total-discoveries MASTER-EXPLORER-THRESHOLD)
                (is-none (map-get? player-titles {player: player, title-id: TITLE-MASTER-EXPLORER})))
            (map-set player-titles {player: player, title-id: TITLE-MASTER-EXPLORER}
                {earned-at: current-height, title-name: "Master Explorer"})
            false
        )

        (ok true)
    )
)

;; Check and award map skins based on worlds completed
(define-private (check-and-award-skins (player principal) (worlds-completed uint) (current-height uint))
    (let
        ()
        (begin
            ;; Ancient Map - Complete 1 world
            (if (and
                    (>= worlds-completed u1)
                    (is-none (map-get? player-skins {player: player, skin-id: SKIN-ANCIENT-MAP})))
                (map-set player-skins {player: player, skin-id: SKIN-ANCIENT-MAP}
                    {unlocked-at: current-height, skin-name: "Ancient Map"})
                false
            )

            ;; Celestial Map - Complete 3 worlds
            (if (and
                    (>= worlds-completed u3)
                    (is-none (map-get? player-skins {player: player, skin-id: SKIN-CELESTIAL-MAP})))
                (map-set player-skins {player: player, skin-id: SKIN-CELESTIAL-MAP}
                    {unlocked-at: current-height, skin-name: "Celestial Map"})
                false
            )

            ;; Legendary Map - Complete 5 worlds
            (if (and
                    (>= worlds-completed u5)
                    (is-none (map-get? player-skins {player: player, skin-id: SKIN-LEGENDARY-MAP})))
                (map-set player-skins {player: player, skin-id: SKIN-LEGENDARY-MAP}
                    {unlocked-at: current-height, skin-name: "Legendary Map"})
                false
            )

            (ok true)
        )
    )
)
