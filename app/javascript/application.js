// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import "lib/connection_alert"
import "lib/missing_frame"

if ("serviceWorker" in navigator) navigator.serviceWorker.register("/service-worker.js")
