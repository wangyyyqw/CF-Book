-- 移除 AI 与标准标签体系，改为自由文本标签。
-- 执行前请先导出备份；本迁移会永久删除 AI 记录和全部标准标签关系。
DROP TABLE IF EXISTS book_standard_tags;
DROP TABLE IF EXISTS standard_tag_aliases;
DROP TABLE IF EXISTS standard_tags;
DROP TABLE IF EXISTS tag_dimensions;
DROP TABLE IF EXISTS ai_classifications;
DROP TABLE IF EXISTS ai_usage;
DROP TABLE IF EXISTS ai_provider_config;
ALTER TABLE books DROP COLUMN title_cleaned_at;
