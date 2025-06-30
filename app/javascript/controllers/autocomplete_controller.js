import { Controller } from "@hotwired/stimulus"
import TomSelect from "tom-select"

export default class extends Controller {
  connect() {
    new TomSelect(this.element, {
      plugins: ['remove_button'],
      create: false,
      valueField: 'id',
      labelField: 'name',
      searchField: 'name',
      placeholder: 'Start typing ingredients...',
      maxOptions: 10,
      load: (query, callback) => {
        if (!query.length) return callback()

        fetch(`/ingredients/autocomplete?q=${encodeURIComponent(query)}`)
            .then(response => response.json())
            .then(results => callback(results))
            .catch(() => callback())
      },
      onItemAdd: function () {
        this.control_input.value = ""
        this.refreshOptions(false)

        this.control_input.blur()
        this.control_input.focus()
      },
      duplicate: false
    })
  }
}
