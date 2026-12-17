
-- ============================================================
-- PROJECT NAME : RESEARCHX
-- PROJECT TYPE : AI MULTI-AGENT RESEARCH SYSTEM
-- DATABASE     : researchx_db
-- DBMS         : MySQL
-- ============================================================

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
SET time_zone = "+00:00";

CREATE DATABASE IF NOT EXISTS researchx_db
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE researchx_db;


-- ============================================================
-- 1. USERS TABLE
-- Stores all registered user accounts
-- All accounts have the same USER access
-- ============================================================

CREATE TABLE IF NOT EXISTS users (

    user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    full_name VARCHAR(120) NOT NULL,

    email VARCHAR(191) NOT NULL UNIQUE,

    password_hash VARCHAR(255) NOT NULL,

    status ENUM('Active', 'Inactive')
        DEFAULT 'Active',

    last_login_at DATETIME DEFAULT NULL,

    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    INDEX idx_users_status (status),
    INDEX idx_users_created (created_at)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 2. RESEARCH MISSIONS TABLE
-- Stores research requests created by users
-- ============================================================

CREATE TABLE IF NOT EXISTS research_missions (

    mission_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    user_id BIGINT UNSIGNED NOT NULL,

    mission_title VARCHAR(255) NOT NULL,

    user_prompt LONGTEXT NOT NULL,

    status ENUM(
        'Pending',
        'Planning',
        'Researching',
        'Analyzing',
        'Writing',
        'Completed',
        'Failed',
        'Cancelled'
    ) DEFAULT 'Pending',

    error_message TEXT DEFAULT NULL,

    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    completed_at DATETIME DEFAULT NULL,

    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_missions_users
        FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_missions_user (user_id),
    INDEX idx_missions_status (status),
    INDEX idx_missions_created (created_at)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 3. AGENT TASKS TABLE
-- Stores tasks performed by individual AI agents
-- ============================================================

CREATE TABLE IF NOT EXISTS agent_tasks (

    task_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    mission_id BIGINT UNSIGNED NOT NULL,

    agent_name VARCHAR(80) NOT NULL,

    task_order SMALLINT UNSIGNED DEFAULT 1,

    task_description TEXT NOT NULL,

    task_output LONGTEXT DEFAULT NULL,

    status ENUM(
        'Pending',
        'Running',
        'Completed',
        'Failed',
        'Skipped'
    ) DEFAULT 'Pending',

    started_at DATETIME DEFAULT NULL,

    completed_at DATETIME DEFAULT NULL,

    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_tasks_missions
        FOREIGN KEY (mission_id)
        REFERENCES research_missions(mission_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_tasks_mission (mission_id),
    INDEX idx_tasks_status (status),
    INDEX idx_tasks_agent (agent_name)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 4. RESEARCH SOURCES TABLE
-- Stores sources collected during research
-- ============================================================

CREATE TABLE IF NOT EXISTS research_sources (

    source_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    mission_id BIGINT UNSIGNED NOT NULL,

    source_title VARCHAR(500) NOT NULL,

    source_url VARCHAR(2048) NOT NULL,

    source_type VARCHAR(60) DEFAULT NULL,

    publisher VARCHAR(255) DEFAULT NULL,

    published_at DATE DEFAULT NULL,

    collected_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    reliability_status ENUM(
        'Unverified',
        'Verified',
        'Rejected'
    ) DEFAULT 'Unverified',

    notes TEXT DEFAULT NULL,

    CONSTRAINT fk_sources_missions
        FOREIGN KEY (mission_id)
        REFERENCES research_missions(mission_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_sources_mission (mission_id),
    INDEX idx_sources_reliability (reliability_status)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 5. RESEARCH FINDINGS TABLE
-- Stores important findings identified by AI agents
-- ============================================================

CREATE TABLE IF NOT EXISTS research_findings (

    finding_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    mission_id BIGINT UNSIGNED NOT NULL,

    source_id BIGINT UNSIGNED DEFAULT NULL,

    finding_type VARCHAR(60) NOT NULL,

    finding_title VARCHAR(255) NOT NULL,

    finding_content LONGTEXT NOT NULL,

    confidence_score DECIMAL(5,2) DEFAULT NULL,

    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_findings_missions
        FOREIGN KEY (mission_id)
        REFERENCES research_missions(mission_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_findings_sources
        FOREIGN KEY (source_id)
        REFERENCES research_sources(source_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,

    INDEX idx_findings_mission (mission_id),
    INDEX idx_findings_source (source_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 6. RESEARCH REPORTS TABLE
-- Stores final AI-generated research reports
-- ============================================================

CREATE TABLE IF NOT EXISTS research_reports (

    report_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    mission_id BIGINT UNSIGNED NOT NULL,

    report_title VARCHAR(255) NOT NULL,

    report_content LONGTEXT DEFAULT NULL,

    file_path VARCHAR(1000) DEFAULT NULL,

    report_format ENUM(
        'PDF',
        'HTML',
        'Markdown'
    ) DEFAULT 'PDF',

    version INT UNSIGNED DEFAULT 1,

    generated_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_reports_missions
        FOREIGN KEY (mission_id)
        REFERENCES research_missions(mission_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    UNIQUE KEY unique_mission_version (mission_id, version),

    INDEX idx_reports_mission (mission_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 7. MISSION ACTIVITY TABLE
-- Stores the progress and activity of each research mission
-- ============================================================

CREATE TABLE IF NOT EXISTS mission_activity (

    activity_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    mission_id BIGINT UNSIGNED NOT NULL,

    activity_type VARCHAR(60) NOT NULL,

    activity_message TEXT NOT NULL,

    activity_time DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_activity_missions
        FOREIGN KEY (mission_id)
        REFERENCES research_missions(mission_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_activity_mission (mission_id),
    INDEX idx_activity_time (activity_time)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 8. AGENT LOGS TABLE
-- Stores execution logs, warnings and errors of AI agents
-- ============================================================

CREATE TABLE IF NOT EXISTS agent_logs (

    log_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    task_id BIGINT UNSIGNED NOT NULL,

    log_level ENUM(
        'INFO',
        'WARNING',
        'ERROR'
    ) DEFAULT 'INFO',

    message TEXT NOT NULL,

    details LONGTEXT DEFAULT NULL,

    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_logs_tasks
        FOREIGN KEY (task_id)
        REFERENCES agent_tasks(task_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_logs_task (task_id),
    INDEX idx_logs_level (log_level),
    INDEX idx_logs_created (created_at)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 9. MISSION FILES TABLE
-- Stores files uploaded by users for research
-- ============================================================

CREATE TABLE IF NOT EXISTS mission_files (

    file_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    mission_id BIGINT UNSIGNED NOT NULL,

    uploaded_by BIGINT UNSIGNED NOT NULL,

    original_filename VARCHAR(255) NOT NULL,

    stored_filename VARCHAR(255) NOT NULL,

    file_path VARCHAR(1000) NOT NULL,

    file_type VARCHAR(100) DEFAULT NULL,

    file_size BIGINT UNSIGNED DEFAULT 0,

    uploaded_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_files_missions
        FOREIGN KEY (mission_id)
        REFERENCES research_missions(mission_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_files_users
        FOREIGN KEY (uploaded_by)
        REFERENCES users(user_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_files_mission (mission_id),
    INDEX idx_files_user (uploaded_by)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- 10. DATABASE VERIFICATION
-- ============================================================

SHOW TABLES;

DESCRIBE users;
DESCRIBE research_missions;
DESCRIBE agent_tasks;
DESCRIBE research_sources;
DESCRIBE research_findings;
DESCRIBE research_reports;
DESCRIBE mission_activity;
DESCRIBE agent_logs;
DESCRIBE mission_files;

-- ============================================================
-- END OF RESEARCHX DATABASE
-- ============================================================
