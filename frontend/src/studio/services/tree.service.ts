export class TreeService {

  isExpanded(

    expandedIds: string[],

    id: string,

  ) {

    return expandedIds.includes(id);

  }

  toggle(

    expandedIds: string[],

    id: string,

  ) {

    if (expandedIds.includes(id)) {

      return expandedIds.filter(item => item !== id);

    }

    return [...expandedIds, id];

  }

}

export const treeService = new TreeService();
