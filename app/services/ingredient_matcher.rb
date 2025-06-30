# app/services/ingredient_matcher.rb
class IngredientMatcher
  SIMILARITY_THRESHOLD = 0.3

  def initialize(terms)
    @terms = Array(terms).map(&:strip).reject(&:blank?).uniq
  end

  def call
    return [] if @terms.empty?

    sql = <<-SQL
      WITH term_list AS (
        SELECT unnest(ARRAY[:terms]) AS term
      ),
      ranked_matches AS (
        SELECT
          t.term,
          i.id,
          i.name,
          i.parent_id,
          i.created_at,
          i.updated_at,
          similarity(i.name, t.term) as score,
          ROW_NUMBER() OVER(PARTITION BY t.term ORDER BY similarity(i.name, t.term) DESC) as rn
        FROM
          term_list t,
          ingredients i
        WHERE
          similarity(i.name, t.term) > :threshold
      )
      SELECT *
      FROM ranked_matches
      WHERE rn = 1
    SQL

    Ingredient.find_by_sql([ sql, { terms: @terms, threshold: SIMILARITY_THRESHOLD } ])
  end
end
