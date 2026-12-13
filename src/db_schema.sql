CREATE TABLE IF NOT EXISTS `chatmembers` (
  `chat` bigint NOT NULL,
  `user` bigint NOT NULL,
  `moderator` tinyint(1) NOT NULL,
  `notifyok` tinyint(1) NOT NULL DEFAULT 1,
  `notifyon` tinyint(1) NOT NULL DEFAULT 1,
  `joinnotify` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`chat`,`user`),
  KEY `chat` (`chat`)
);

CREATE TABLE IF NOT EXISTS `complaints` (
  `id` int NOT NULL AUTO_INCREMENT,
  `chat` bigint NOT NULL,
  `message` int NOT NULL,
  `complainant` bigint NOT NULL,
  `createdat` bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `chat` (`chat`,`message`) USING BTREE
);

CREATE TABLE IF NOT EXISTS `memberships` (
  `chat` bigint NOT NULL,
  `user` bigint NOT NULL,
  `appearance` bigint NOT NULL,
  PRIMARY KEY (`chat`,`user`)
);

CREATE TABLE IF NOT EXISTS `messages` (
  `chat` bigint NOT NULL,
  `message` int NOT NULL,
  `user` bigint NOT NULL,
  `executor` bigint NOT NULL,
  `isspam` int NOT NULL,
  `username` varchar(191) CHARACTER SET utf8mb4 NOT NULL,
  `createdat` bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (`chat`,`message`)
);

CREATE TABLE IF NOT EXISTS `reactions` (
  `chat` bigint NOT NULL,
  `message` int NOT NULL,
  `user` bigint NOT NULL,
  `executor` bigint NOT NULL,
  `isspam` int NOT NULL,
  `username` varchar(191) CHARACTER SET utf8mb4 NOT NULL,
  `createdat` bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (`chat`,`user`)
);

CREATE TABLE IF NOT EXISTS `users` (
  `id` bigint NOT NULL,
  `appearance` bigint NOT NULL,
  `name` varchar(256) NOT NULL,
  `rate` int NOT NULL,
  `spammer` int NOT NULL,
  PRIMARY KEY (`id`)
);

CREATE TABLE IF NOT EXISTS `claims` (
  `ckey` varchar(40) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `claimant` bigint NOT NULL,
  `author` bigint NOT NULL DEFAULT 0,
  `chat` bigint NOT NULL DEFAULT 0,
  `message` int NOT NULL DEFAULT 0,
  `isspam` int NOT NULL,
  `status` int NOT NULL,
  `createdat` bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (`ckey`,`claimant`)
);

CREATE TABLE IF NOT EXISTS `verdicts` (
  `ckey` varchar(40) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `isspam` int NOT NULL,
  `executor` bigint NOT NULL,
  `overturned` tinyint(1) NOT NULL DEFAULT 0,
  `createdat` bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (`ckey`)
);
