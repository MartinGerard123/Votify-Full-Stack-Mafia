import urllib.request
import urllib.error

try:
    # First, test getting ranking
    req = urllib.request.Request('http://localhost:8080/api/votaciones/1/ranking?filtro=POPULAR')
    with urllib.request.urlopen(req) as response:
        print("Ranking Response:")
        print(response.read().decode('utf-8'))
except urllib.error.HTTPError as e:
    print(f"Ranking Error {e.code}: {e.read().decode('utf-8')}")
except Exception as e:
    print(f"Ranking Failed: {e}")

try:
    # Test getting projects for event 1
    req = urllib.request.Request('http://localhost:8080/api/proyectos/evento/1')
    with urllib.request.urlopen(req) as response:
        print("\nProjects Response:")
        print(response.read().decode('utf-8'))
except urllib.error.HTTPError as e:
    print(f"\nProjects Error {e.code}: {e.read().decode('utf-8')}")
except Exception as e:
    print(f"\nProjects Failed: {e}")

# Try getting feedback for project 1
try:
    req = urllib.request.Request('http://localhost:8080/api/proyectos/1/feedback?filtro=POPULAR')
    with urllib.request.urlopen(req) as response:
        print("\nFeedback Project 1 Response:")
        print(response.read().decode('utf-8'))
except urllib.error.HTTPError as e:
    print(f"\nFeedback Project 1 Error {e.code}: {e.read().decode('utf-8')}")
except Exception as e:
    print(f"\nFeedback Project 1 Failed: {e}")

