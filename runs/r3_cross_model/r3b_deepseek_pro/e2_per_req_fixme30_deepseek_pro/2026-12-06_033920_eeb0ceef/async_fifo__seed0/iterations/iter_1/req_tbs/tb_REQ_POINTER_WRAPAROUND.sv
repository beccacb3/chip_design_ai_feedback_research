// Testbench for REQ_POINTER_WRAPAROUND
// Verifies binary-to-Gray conversion and occupancy calculation across wraparound
module tb_REQ_POINTER_WRAPAROUND;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Derived thresholds for almost-full and almost-empty
    // afull asserts when occupancy >= FULL_DP - 1 but not yet full
    // aempty asserts when occupancy <= EMPTY_DP + 1 but not yet empty
    localparam AFULL_THRESHOLD = FULL_DP - 1;
    localparam AEMPTY_THRESHOLD = EMPTY_DP + 1;

    // Testbench signals
    logic wr_clk;
    logic wr_reset_n;
    logic wr_en;
    logic [W-1:0] wr_data;
    logic full;
    logic afull;
    logic rd_clk;
    logic rd_reset_n;
    logic rd_en;
    logic empty;
    logic aempty;
    logic [W-1:0] rd_data;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Clock generation
    // Write clock: period 10ns
    always #5 wr_clk = ~wr_clk;
    // Read clock: period 14ns (asymmetric to exercise CDC)
    always #7 rd_clk = ~rd_clk;

    // Expected data model
    logic [W-1:0] expected_data_q [$];  // queue to track expected data
    int wr_count_exp;  // expected number of elements written
    int rd_count_exp;  // expected number of elements read

    // Task: apply write reset
    task automatic wr_reset();
        wr_reset_n = 1'b0;
        wr_en = 1'b0;
        wr_data = '0;
        @(posedge wr_clk);
        @(posedge wr_clk);
        wr_reset_n = 1'b1;
        @(posedge wr_clk);
    endtask

    // Task: apply read reset
    task automatic rd_reset();
        rd_reset_n = 1'b0;
        rd_en = 1'b0;
        @(posedge rd_clk);
        @(posedge rd_clk);
        rd_reset_n = 1'b1;
        @(posedge rd_clk);
    endtask

    // Task: perform a single write
    task automatic do_write(input logic [W-1:0] data);
        @(posedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 1'b0;
        // Update expected model
        expected_data_q.push_back(data);
        wr_count_exp++;
    endtask

    // Task: perform a single read and check data
    task automatic do_read_check();
        logic [W-1:0] expected_val;
        @(posedge rd_clk);
        rd_en = 1'b1;
        @(posedge rd_clk);
        rd_en = 1'b0;
        // Wait for read data to settle (registered or combinational)
        repeat (2) @(posedge rd_clk);
        // Check data
        if (expected_data_q.size() == 0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read when expected queue empty");
        end
        expected_val = expected_data_q.pop_front();
        if (rd_data !== expected_val) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch. Expected %0h, got %0h",
                   expected_val, rd_data);
        end
        rd_count_exp++;
    endtask

    // Task: wait for write-side occupancy to stabilize
    task automatic wait_wr_stable();
        repeat (5) @(posedge wr_clk);
    endtask

    // Task: wait for read-side occupancy to stabilize
    task automatic wait_rd_stable();
        repeat (5) @(posedge rd_clk);
    endtask

    // Function: check full/empty/afull/aempty against expected occupancy
    function automatic void check_status(
        input int occupancy,
        input logic full_val,
        input logic empty_val,
        input logic afull_val,
        input logic aempty_val,
        input string domain
    );
        // Full check: occupancy == DP
        if (occupancy == DP) begin
            if (full_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected full=1 when occupancy=%0d, got full=%0b",
                       domain, occupancy, full_val);
            end
        end else begin
            if (full_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected full=0 when occupancy=%0d, got full=%0b",
                       domain, occupancy, full_val);
            end
        end

        // Empty check: occupancy == 0
        if (occupancy == 0) begin
            if (empty_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected empty=1 when occupancy=%0d, got empty=%0b",
                       domain, occupancy, empty_val);
            end
        end else begin
            if (empty_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected empty=0 when occupancy=%0d, got empty=%0b",
                       domain, occupancy, empty_val);
            end
        end

        // Almost full: occupancy >= AFULL_THRESHOLD but not yet full
        // afull warns before full; may or may not assert when exactly full
        if (occupancy >= AFULL_THRESHOLD && occupancy < DP) begin
            if (afull_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected afull=1 when occupancy=%0d (threshold=%0d), got afull=%0b",
                       domain, occupancy, AFULL_THRESHOLD, afull_val);
            end
        end else if (occupancy < AFULL_THRESHOLD) begin
            if (afull_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected afull=0 when occupancy=%0d (threshold=%0d), got afull=%0b",
                       domain, occupancy, AFULL_THRESHOLD, afull_val);
            end
        end
        // When occupancy == DP (full), afull behavior is implementation-defined;
        // we do not check afull at exact full to avoid false failures.

        // Almost empty: occupancy <= AEMPTY_THRESHOLD but not yet empty
        // aempty warns before empty; may or may not assert when exactly empty
        if (occupancy <= AEMPTY_THRESHOLD && occupancy > 0) begin
            if (aempty_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected aempty=1 when occupancy=%0d (threshold=%0d), got aempty=%0b",
                       domain, occupancy, AEMPTY_THRESHOLD, aempty_val);
            end
        end else if (occupancy > AEMPTY_THRESHOLD) begin
            if (aempty_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected aempty=0 when occupancy=%0d (threshold=%0d), got aempty=%0b",
                       domain, occupancy, AEMPTY_THRESHOLD, aempty_val);
            end
        end
        // When occupancy == 0 (empty), aempty behavior is implementation-defined;
        // we do not check aempty at exact empty to avoid false failures.
    endfunction

    // Main test sequence
    initial begin
        // Initialize clocks
        wr_clk = 1'b0;
        rd_clk = 1'b0;

        // Initialize expected model
        expected_data_q = {};
        wr_count_exp = 0;
        rd_count_exp = 0;

        // Apply resets
        wr_reset();
        rd_reset();

        // After reset, check empty
        wait_wr_stable();
        wait_rd_stable();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] After reset, expected empty=1, got empty=%0b", empty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] After reset, expected full=0, got full=%0b", full);
        end

        // ============================================
        // SCENARIO: write_count_normal
        // Write DP elements (0 to DP-1) without wraparound
        // ============================================
        $display("Starting write_count_normal test...");
        for (int i = 0; i < DP; i++) begin
            do_write(i);
            wait_wr_stable();
            // Check occupancy on write side
            check_status(wr_count_exp - rd_count_exp, full, empty, afull, aempty, "wr_domain");
        end
        // After DP writes, should be full
        wait_wr_stable();
        wait_rd_stable();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_normal: expected full=1 after %0d writes, got full=%0b", DP, full);
        end
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_normal: expected empty=0 after %0d writes, got empty=%0b", DP, empty);
        end
        $display("write_count_normal PASSED");

        // ============================================
        // SCENARIO: read_count_normal
        // Read all DP elements without wraparound
        // ============================================
        $display("Starting read_count_normal test...");
        for (int i = 0; i < DP; i++) begin
            do_read_check();
            wait_rd_stable();
            // Check occupancy on read side
            check_status(wr_count_exp - rd_count_exp, full, empty, afull, aempty, "rd_domain");
        end
        // After DP reads, should be empty
        wait_wr_stable();
        wait_rd_stable();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_normal: expected empty=1 after %0d reads, got empty=%0b", DP, empty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_normal: expected full=0 after %0d reads, got full=%0b", DP, full);
        end
        $display("read_count_normal PASSED");

        // ============================================
        // SCENARIO: write_count_wrapped
        // Write more than DP elements to cause pointer wraparound
        // First fill FIFO, then read some, then write more
        // ============================================
        $display("Starting write_count_wrapped test...");

        // Fill FIFO again (DP writes)
        for (int i = 0; i < DP; i++) begin
            do_write(i + DP);  // use different data values
            wait_wr_stable();
        end
        // Should be full
        wait_wr_stable();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: expected full=1 after fill, got full=%0b", full);
        end

        // Read 2 elements to make room
        do_read_check();
        wait_rd_stable();
        do_read_check();
        wait_rd_stable();

        // Now write 2 more elements (this will cause write pointer to wrap around)
        for (int i = 0; i < 2; i++) begin
            do_write(i + 2*DP);
            wait_wr_stable();
            check_status(wr_count_exp - rd_count_exp, full, empty, afull, aempty, "wr_domain");
        end

        // Should be full again
        wait_wr_stable();
        wait_rd_stable();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: expected full=1 after wrap writes, got full=%0b", full);
        end
        $display("write_count_wrapped PASSED");

        // ============================================
        // SCENARIO: read_count_wrapped
        // Read all elements to cause read pointer wraparound
        // ============================================
        $display("Starting read_count_wrapped test...");

        // Read all DP elements (causes read pointer to wrap)
        for (int i = 0; i < DP; i++) begin
            do_read_check();
            wait_rd_stable();
            check_status(wr_count_exp - rd_count_exp, full, empty, afull, aempty, "rd_domain");
        end

        // Should be empty
        wait_wr_stable();
        wait_rd_stable();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: expected empty=1 after all reads, got empty=%0b", empty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: expected full=0 after all reads, got full=%0b", full);
        end

        // Verify expected queue is empty
        if (expected_data_q.size() != 0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Expected data queue not empty after all reads");
        end
        $display("read_count_wrapped PASSED");

        // ============================================
        // Additional corner case: multiple wraparounds
        // Write and read through multiple full cycles
        // ============================================
        $display("Starting multiple_wraparound test...");

        // Perform 3 full fill-and-empty cycles
        for (int cycle = 0; cycle < 3; cycle++) begin
            // Fill FIFO
            for (int i = 0; i < DP; i++) begin
                do_write(cycle * DP + i + 100);  // unique data per cycle
                wait_wr_stable();
            end
            // Check full
            wait_wr_stable();
            wait_rd_stable();
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] multiple_wraparound cycle %0d: expected full=1 after fill", cycle);
            end

            // Empty FIFO
            for (int i = 0; i < DP; i++) begin
                do_read_check();
                wait_rd_stable();
            end
            // Check empty
            wait_wr_stable();
            wait_rd_stable();
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] multiple_wraparound cycle %0d: expected empty=1 after drain", cycle);
            end
        end
        $display("multiple_wraparound PASSED");

        // ============================================
        // Corner case: almost full and almost empty during wraparound
        // ============================================
        $display("Starting afull_aempty_wraparound test...");

        // Fill to DP-1 (should assert afull since occupancy >= AFULL_THRESHOLD and < DP)
        for (int i = 0; i < DP-1; i++) begin
            do_write(i + 200);
            wait_wr_stable();
        end
        wait_wr_stable();
        wait_rd_stable();
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected afull=1 at occupancy %0d, got afull=%0b", DP-1, afull);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected full=0 at occupancy %0d, got full=%0b", DP-1, full);
        end

        // Write one more to become full
        do_write(DP-1 + 200);
        wait_wr_stable();
        wait_rd_stable();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected full=1 at occupancy %0d, got full=%0b", DP, full);
        end

        // Read until occupancy = 1 (should assert aempty since occupancy <= AEMPTY_THRESHOLD and > 0)
        for (int i = 0; i < DP-1; i++) begin
            do_read_check();
            wait_rd_stable();
        end
        wait_wr_stable();
        wait_rd_stable();
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected aempty=1 at occupancy 1, got aempty=%0b", aempty);
        end
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected empty=0 at occupancy 1, got empty=%0b", empty);
        end

        // Read last element
        do_read_check();
        wait_rd_stable();
        wait_wr_stable();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected empty=1 at occupancy 0, got empty=%0b", empty);
        end
        $display("afull_aempty_wraparound PASSED");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        $finish;
    end

endmodule
