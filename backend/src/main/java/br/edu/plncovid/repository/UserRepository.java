package br.edu.plncovid.repository;

import br.edu.plncovid.domain.User;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface UserRepository extends JpaRepository<User, Long> {
    Optional<User> findByEmail(String email);
    Optional<User> findByGoogleSub(String googleSub);
    boolean existsByEmail(String email);
    List<User> findTop20ByRankingOptOutFalseOrderByXpDescIdAsc();
}
