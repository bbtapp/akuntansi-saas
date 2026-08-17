export class PersistenceService {

  save(key: string, value: unknown) {

    localStorage.setItem(

      key,

      JSON.stringify(value)

    );

  }

  load<T>(key: string): T | null {

    const value = localStorage.getItem(key);

    if (!value) {

      return null;

    }

    return JSON.parse(value) as T;

  }

  remove(key: string) {

    localStorage.removeItem(key);

  }

  clear() {

    localStorage.clear();

  }

}

export const persistence = new PersistenceService();
