# Recipe finder

## Overview

This task implements software that helps users find the most relevant recipes that they can prepare with the ingredients that they have at home.

## Key features

- Pantry-based search: Find recipes you can make with the ingredients you already own.
- Intelligent ranking: Results are sorted to prioritize recipes that require the fewest additional ingredients.
- Ingredient exclusion: Filter out recipes containing ingredients you dislike or are allergic to.
- Category filtering: Narrow your search to specific meal types like "Banana Bread", "Chili" or "Desserts".
- Smart autocomplete: An intuitive ingredient search box that helps users quickly and accurately build their pantry list, preventing conflicting entries.

## User stories
Here are a few user stories that illustrate the primary goals of the application.

#### Finding dinner with what's in the fridge
As a home cook, I want to list the ingredients I have in my pantry, so that I can find recipes I can make for dinner tonight without a trip to the store.
   
Acceptance Criteria:
The user can navigate to a search page.
The user can type "chicken" into a search box, see an autocomplete suggestion, and add it to their "pantry list".
They can repeat this process for "egg" and "onion".
Upon searching, the results list appears.
The filtered results are ranked by the least amount of ingredients missing.
Each result clearly displays which, if any, ingredients are missing for that recipe.

#### Cooking with a dietary restriction
As a user with a food allergy, I want to find recipes while explicitly excluding certain ingredients, so that I can cook safely and avoid an allergic reaction.

Acceptance Criteria:
The user can add "chicken", "rice", "salt", "pepper", "onion", "garlic", "broth", "carrot", "olive oil" and "mushroom" to their pantry list.
There is a separate input field or section to list ingredients to "exclude".
The user types "flour" into the exclusion list.
When the search is executed, no recipes containing flour appear in the results, regardless of how well they match with other ingredients.
The filtered results are still ranked by the best match for the pantry ingredients.

#### Finding a specific type of meal
As a meal planner, I want to filter my recipe search by a category like "Banana Bread", so that I can find a sweet treat to make instead of another main course.

Acceptance Criteria:
The user adds "flour", "sugar", "egg", "butter", "salt", "baking soda" and "banana" to their pantry list.
The user sees a dropdown or a set of selectable tags for categories ("Apple Pie", "Desserts", "Appetizers and Snacks", etc.).
The user selects the "Banana Bread" category.
The search results only contain recipes from the "Banana Bread" category.
The results are still ranked based on the best match for the included ingredients.

## Technical overview

#### Data processing
The application's knowledge base is built by the IngredientProcessor class, which runs as a Rake task to seed the database from a raw recipes.json file. This is a multi-stage pipeline:

1. Parsing & Cleaning: 
   - Raw ingredient strings like "2 1/4 cups all-purpose flour, sifted" are parsed using the Ingreedy gem to extract quantity, unit, and the core ingredient name. Ingreedy was chosen because if it's high precision rate, and because it separates the quantity in a hash which can be used in future upgrades of the application.
   - Text is lowercased and special characters are removed.
   - Configurable "stop words" (e.g., "fresh", "chopped") are stripped out via config/ingredients/stop_words.yml.
   - Words are singularized to create a canonical name (e.g., "onions" becomes "onion").
   - A list of aliases (aliases.yml) is used to merge variations (e.g., "fetum cheese" maps to "feta cheese").

2. Building the Ingredient Hierarchy. This hierarchy is built in two ways:
   - A predefined hierarchy is loaded from known_parents.yml to establish clear, top-down relationships.
   - The processor then infers additional relationships by finding ingredients whose names are contained within others (e.g., "chicken breast" is correctly identified as a child of "chicken"). This setup was built so you can include/exclude whole trees of ingredients. For example, we don't expect user to known which type of cheese he has - he will simply input "cheese".
   - This hierarchy is managed using the closure_tree gem, which allows for efficient querying of all descendants or ancestors of a given ingredient.

3. Seeding the Database: 
   - With the canonical ingredients and their hierarchy established, the processor iterates through the raw recipes. 
   - It maps each raw ingredient string to its canonical Ingredient record and creates the Recipe and RecipeIngredient associations in the database.

#### Recipe search algorithm
The user-facing search is handled by RecipeFinderService, which is optimized for both relevance and performance. The search is executed in a couple of steps:

1. Guided selection & Canonical lookup. There we have two main features:
   - Autocomplete - This serves as the first line of defense, guiding users to select valid, existing ingredients and preventing most typos.
   - Fuzzy matching - It uses a powerful raw SQL query leveraging PostgreSQL's pg_trgm extension for fuzzy string matching

2. Conflict resolution & hierarchy expansion
   - It uses closure_tree methods to expand single ingredients into entire families (e.g., excluding "cheese" also excludes "cheddar")
   - It uses set theory (include_ids - exclude_ids) to resolve conflicts, ensuring the final list of ingredient IDs to search for is logical and correct.

3. Database selection and in-memory scoring and ranking
   - To ensure performance, the service first runs a highly optimized SQL query to find up to 1000 candidate recipes. This query identifies recipes with the most matching ingredients directly in the database, avoiding loading the entire recipe table into memory.
   - Only the small set of candidate recipes is loaded into memory with their ingredients preloaded.
   - The results are sorted using a multi-level ranking system to ensure the most useful recipes appear first:
   - By lowest missing_count (ascending).
   - Then by highest match_count (descending).
   - As a final tie-breaker, by highest recipe rating (descending).

This design ensures the application remains fast and responsive, even with a large dataset, while providing highly relevant, intelligently ranked results.

### Demo

You can test the application on https://recipe-finder-pennylane-afde19bb78f6.herokuapp.com

### Local setup

To run the app locally first create setup with:

```BASH
bundle exec rails db:migrate
bundle exec rake data:process_all
```

then start the server with

```BASH
rails s
```

### Testing

To run the test suite:

```BASH
bundle exec rspec
```

### Linting

To run RuboCop:

```BASH
rubocop
```
