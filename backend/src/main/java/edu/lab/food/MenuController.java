package edu.lab.food;
import java.util.*;
import java.util.concurrent.CopyOnWriteArrayList;
import org.springframework.web.bind.annotation.*;
@RestController
@RequestMapping("/api")
@CrossOrigin(origins = "*")
public class MenuController {
  private final List<Map<String,Object>> menu = new CopyOnWriteArrayList<>(List.of(
    Map.of("id",1,"name","Margherita Pizza","price",249),
    Map.of("id",2,"name","Veg Burger","price",129),
    Map.of("id",3,"name","Pasta Alfredo","price",199)));
  @GetMapping("/menu") public List<Map<String,Object>> menu() { return menu; }
  @PostMapping("/orders") public Map<String,Object> order(@RequestBody Map<String,Object> body) {
    return Map.of("message","Demo order received","orderId","FOOD-"+System.currentTimeMillis(),"items",body.getOrDefault("items",List.of()));
  }
  @GetMapping("/health") public Map<String,String> health() { return Map.of("status","ok"); }

  /**
   * Controlled latency endpoint for demonstrating the Grafana 95th-percentile latency alert.
   */
  @GetMapping("/slow")
  public Map<String,Object> slow(@RequestParam(defaultValue = "1500") long delayMs) throws InterruptedException {
    long boundedDelay = Math.max(0L, Math.min(delayMs, 5000L));
    Thread.sleep(boundedDelay);
    return Map.of("status", "ok", "delayMs", boundedDelay);
  }
}

@RestController
class HealthController {
  @GetMapping("/health") public Map<String,String> health() { return Map.of("status","ok"); }

  /**
   * Controlled latency endpoint for demonstrating the Grafana 95th-percentile latency alert.
   */
  @GetMapping("/slow")
  public Map<String,Object> slow(@RequestParam(defaultValue = "1500") long delayMs) throws InterruptedException {
    long boundedDelay = Math.max(0L, Math.min(delayMs, 5000L));
    Thread.sleep(boundedDelay);
    return Map.of("status", "ok", "delayMs", boundedDelay);
  }
}
