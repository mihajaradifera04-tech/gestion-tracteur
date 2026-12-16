<?php
class Database {
  static function connect(): PDO {
    $path = __DIR__ . '/../database/coop.sqlite';
    $db = new PDO('sqlite:' . $path);
    $db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    $db->exec('PRAGMA foreign_keys = ON');
    if (!file_exists($path . '.ready')) {
      $db->exec(file_get_contents(__DIR__ . '/../database/schema.sql'));
      $db->exec(file_get_contents(__DIR__ . '/../database/seed.sql'));
      file_put_contents($path . '.ready', 'ok');
    }
    return $db;
  }
}
class Pages {
  static function e($v): string { return htmlspecialchars((string)$v, ENT_QUOTES, 'UTF-8'); }
  static function page(string $title, string $content): void {
    echo '<!doctype html><html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>'.self::e($title).'</title><link rel="stylesheet" href="/style.css"><body><header><h1>Coopérative agricole</h1><nav><a href="/intervention">Saisie</a><a href="/jour">Activité par jour</a><a href="/salaires">Salaires</a><a href="/disponibilite">Disponibilité</a></nav></header><main><h2>'.self::e($title).'</h2>'.$content.'</main></body></html>';
  }
  static function home(): void { Flight::redirect('/jour?date=2026-06-01'); }
  static function intervention(): void {
    $db=Flight::get('db'); $msg='';
    if ($_SERVER['REQUEST_METHOD']==='POST') {
      try {
        $q=$db->prepare('INSERT INTO interventions(tracteur_id,chauffeur_id,parcelle_id,debut,fin,recette,gasoil) VALUES(?,?,?,?,?,?,?)');
        $q->execute([(int)$_POST['tracteur'],(int)$_POST['chauffeur'],(int)$_POST['parcelle'],str_replace('T',' ',$_POST['debut']),str_replace('T',' ',$_POST['fin']),(float)$_POST['recette'],(float)$_POST['gasoil']]);
        $msg='<p class="ok">Intervention enregistrée.</p>';
      } catch(Throwable $e) { $msg='<p class="error">Erreur : '.self::e($e->getMessage()).'</p>'; }
    }
    $tracteurs=$db->query('SELECT * FROM tracteurs')->fetchAll(PDO::FETCH_ASSOC); $chauffeurs=$db->query('SELECT * FROM chauffeurs')->fetchAll(PDO::FETCH_ASSOC); $parcelles=$db->query('SELECT * FROM parcelles')->fetchAll(PDO::FETCH_ASSOC);
    $opts=fn($rows,$label)=>implode('',array_map(fn($r)=>'<option value="'.$r['id'].'">'.self::e($label($r)).'</option>',$rows));
    self::page('Saisir une intervention',$msg.'<form method="post"><label>Tracteur<select name="tracteur">'.$opts($tracteurs,fn($r)=>$r['immatriculation'].' — '.$r['modele']).'</select></label><label>Chauffeur<select name="chauffeur">'.$opts($chauffeurs,fn($r)=>$r['nom']).'</select></label><label>Parcelle<select name="parcelle">'.$opts($parcelles,fn($r)=>$r['nom'].' ('.$r['surface_ha'].' ha)').'</select></label><label>Début<input required type="datetime-local" name="debut"></label><label>Fin<input required type="datetime-local" name="fin"></label><label>Recette (Ar)<input required min="0" step="1" type="number" name="recette"></label><label>Gasoil (Ar)<input required min="0" step="1" type="number" name="gasoil"></label><button>Enregistrer</button></form>');
  }
  static function jour(): void {
    $date=$_GET['date']??date('Y-m-d'); $q=Flight::get('db')->prepare("SELECT date(i.debut) jour,t.immatriculation tracteur,c.nom chauffeur,round(sum(p.surface_ha),2) hectares,sum(i.recette) recette,sum(i.gasoil) gasoil,sum(i.recette-i.gasoil) benefice FROM interventions i JOIN tracteurs t ON t.id=i.tracteur_id JOIN chauffeurs c ON c.id=i.chauffeur_id JOIN parcelles p ON p.id=i.parcelle_id WHERE date(i.debut)=? GROUP BY jour,t.id,c.id ORDER BY t.immatriculation"); $q->execute([$date]);
    self::page('Activité par jour','<form method="get"><label>Date<input type="date" name="date" value="'.self::e($date).'"></label><button>Filtrer</button></form>'.self::table($q->fetchAll(PDO::FETCH_ASSOC)));
  }
  static function salaires(): void {
    $db=Flight::get('db'); $msg='';
    if ($_SERVER['REQUEST_METHOD']==='POST') { $q=$db->prepare('INSERT INTO taux_salaire(date_effet,taux_bas,taux_haut) VALUES(?,?,?)'); $q->execute([$_POST['date_effet'],(float)$_POST['bas']/100,(float)$_POST['haut']/100]); $msg='<p class="ok">Nouveaux taux enregistrés à partir du '.self::e($_POST['date_effet']).'.</p>'; }
    $sql="WITH recettes AS (SELECT date(i.debut) jour,i.chauffeur_id,i.tracteur_id,sum(i.recette) recette FROM interventions i GROUP BY jour,i.chauffeur_id,i.tracteur_id), taux AS (SELECT r.*,t.recette_minimum,c.nom chauffeur,(SELECT taux_bas FROM taux_salaire WHERE date_effet<=r.jour ORDER BY date_effet DESC LIMIT 1) bas,(SELECT taux_haut FROM taux_salaire WHERE date_effet<=r.jour ORDER BY date_effet DESC LIMIT 1) haut FROM recettes r JOIN tracteurs t ON t.id=r.tracteur_id JOIN chauffeurs c ON c.id=r.chauffeur_id) SELECT jour,chauffeur,recette,recette_minimum,CASE WHEN recette>=recette_minimum THEN round(recette*haut,2) ELSE round(recette*bas,2) END salaire,CASE WHEN recette>=recette_minimum THEN haut ELSE bas END*100 taux_pct FROM taux ORDER BY jour,chauffeur";
    self::page('Salaires journaliers',$msg.'<form method="post"><label>Date d’effet<input required type="date" name="date_effet" value="'.date('Y-m-d').'"></label><label>Taux inférieur (%)<input required type="number" min="0" max="100" step="0.1" name="bas" value="6"></label><label>Taux supérieur (%)<input required type="number" min="0" max="100" step="0.1" name="haut" value="20"></label><button>Modifier les taux</button></form><p>Les taux sont historisés par date d’effet : les journées passées conservent leur taux.</p>'.self::table($db->query($sql)->fetchAll(PDO::FETCH_ASSOC)));
  }
  static function disponibilite(): void {
    $date=$_GET['date']??date('Y-m-d'); $q=Flight::get('db')->prepare("SELECT immatriculation,modele FROM tracteurs WHERE id NOT IN (SELECT tracteur_id FROM pannes WHERE date(debut)<=? AND date(fin)>=?)"); $q->execute([$date,$date]);
    self::page('Tracteurs disponibles','<form><label>Date<input type="date" name="date" value="'.self::e($date).'"></label><button>Rechercher</button></form>'.self::table($q->fetchAll(PDO::FETCH_ASSOC)));
  }
  static function table(array $rows): string { if(!$rows)return '<p>Aucun résultat.</p>'; $s='<div class="table"><table><thead><tr>'; foreach(array_keys($rows[0]) as $k)$s.='<th>'.self::e($k).'</th>'; $s.='</tr></thead><tbody>'; foreach($rows as $r){$s.='<tr>';foreach($r as $v)$s.='<td>'.self::e($v).'</td>'; $s.='</tr>';}return $s.'</tbody></table></div>'; }
}
