`timescale 1ns / 1ps

module tb_wishboneArb;

    // DUT signals
    logic        clk;
    logic        rst;
    logic [7:0]  addr0_i, addr1_i, addr2_i;
    logic [7:0]  data0_i, data1_i, data2_i;
    logic        stb0_i, stb1_i, stb2_i;
    logic        we0_i,  we1_i,  we2_i;
    logic        req0,   req1,   req2;
    logic        gnt0,   gnt1,   gnt2;
    logic [7:0]  addr_o;
    logic [7:0]  data_o;
    logic        stb_o;
    logic        we_o;

    // DUT instantiation
    wishboneArb dut (
        .clk     (clk),
        .rst     (rst),
        .addr0_i (addr0_i),
        .data0_i (data0_i),
        .stb0_i  (stb0_i),
        .we0_i   (we0_i),
        .req0    (req0),
        .gnt0    (gnt0),
        .addr1_i (addr1_i),
        .data1_i (data1_i),
        .stb1_i  (stb1_i),
        .we1_i   (we1_i),
        .req1    (req1),
        .gnt1    (gnt1),
        .addr2_i (addr2_i),
        .data2_i (data2_i),
        .stb2_i  (stb2_i),
        .we2_i   (we2_i),
        .req2    (req2),
        .gnt2    (gnt2),
        .addr_o  (addr_o),
        .data_o  (data_o),
        .stb_o   (stb_o),
        .we_o    (we_o)
    );

    // Timeout constant for wait loops
    localparam int TIMEOUT_CYCLES = 1000;

    // Clock generation
    always #5 clk = ~clk;  // 100 MHz clock

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to initialize all master inputs to idle
    task automatic init_masters();
        addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
        addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
        addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
    endtask

    // Task to drive a master's signals and wait for grant with timeout
    task automatic drive_master_and_wait_grant(
        input int master_id,
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic stb,
        input logic we
    );
        int cycle_count;
        case (master_id)
            0: begin
                addr0_i <= addr; data0_i <= data; stb0_i <= stb; we0_i <= we; req0 <= 1'b1;
                cycle_count = 0;
                while (!gnt0) begin
                    @(posedge clk);
                    cycle_count++;
                    if (cycle_count > TIMEOUT_CYCLES)
                        $fatal(1, "FAIL: Timeout waiting for gnt0 in drive_master_and_wait_grant");
                end
            end
            1: begin
                addr1_i <= addr; data1_i <= data; stb1_i <= stb; we1_i <= we; req1 <= 1'b1;
                cycle_count = 0;
                while (!gnt1) begin
                    @(posedge clk);
                    cycle_count++;
                    if (cycle_count > TIMEOUT_CYCLES)
                        $fatal(1, "FAIL: Timeout waiting for gnt1 in drive_master_and_wait_grant");
                end
            end
            2: begin
                addr2_i <= addr; data2_i <= data; stb2_i <= stb; we2_i <= we; req2 <= 1'b1;
                cycle_count = 0;
                while (!gnt2) begin
                    @(posedge clk);
                    cycle_count++;
                    if (cycle_count > TIMEOUT_CYCLES)
                        $fatal(1, "FAIL: Timeout waiting for gnt2 in drive_master_and_wait_grant");
                end
            end
            default: $fatal(1, "FAIL: Invalid master_id in drive_master_and_wait_grant");
        endcase
    endtask

    // Task to deassert a master's request
    task automatic deassert_master(input int master_id);
        case (master_id)
            0: begin req0 <= 1'b0; stb0_i <= 1'b0; end
            1: begin req1 <= 1'b0; stb1_i <= 1'b0; end
            2: begin req2 <= 1'b0; stb2_i <= 1'b0; end
            default: $fatal(1, "FAIL: Invalid master_id in deassert_master");
        endcase
    endtask

    // Task to wait for grant deassertion after request removal with timeout
    task automatic wait_grant_deassert(input int master_id);
        int cycle_count;
        cycle_count = 0;
        case (master_id)
            0: while (gnt0) begin
                   @(posedge clk);
                   cycle_count++;
                   if (cycle_count > TIMEOUT_CYCLES)
                       $fatal(1, "FAIL: Timeout waiting for gnt0 deassertion");
               end
            1: while (gnt1) begin
                   @(posedge clk);
                   cycle_count++;
                   if (cycle_count > TIMEOUT_CYCLES)
                       $fatal(1, "FAIL: Timeout waiting for gnt1 deassertion");
               end
            2: while (gnt2) begin
                   @(posedge clk);
                   cycle_count++;
                   if (cycle_count > TIMEOUT_CYCLES)
                       $fatal(1, "FAIL: Timeout waiting for gnt2 deassertion");
               end
            default: $fatal(1, "FAIL: Invalid master_id in wait_grant_deassert");
        endcase
    endtask

    // Task to wait for a specific grant to be asserted with timeout
    task automatic wait_grant_assert(input int master_id);
        int cycle_count;
        cycle_count = 0;
        case (master_id)
            0: while (!gnt0) begin
                   @(posedge clk);
                   cycle_count++;
                   if (cycle_count > TIMEOUT_CYCLES)
                       $fatal(1, "FAIL: Timeout waiting for gnt0 assertion");
               end
            1: while (!gnt1) begin
                   @(posedge clk);
                   cycle_count++;
                   if (cycle_count > TIMEOUT_CYCLES)
                       $fatal(1, "FAIL: Timeout waiting for gnt1 assertion");
               end
            2: while (!gnt2) begin
                   @(posedge clk);
                   cycle_count++;
                   if (cycle_count > TIMEOUT_CYCLES)
                       $fatal(1, "FAIL: Timeout waiting for gnt2 assertion");
               end
            default: $fatal(1, "FAIL: Invalid master_id in wait_grant_assert");
        endcase
    endtask

    // Task to check outputs against expected values when a master is granted
    task automatic check_granted_outputs(
        input logic [7:0] exp_addr,
        input logic [7:0] exp_data,
        input logic       exp_stb,
        input logic       exp_we,
        input logic       exp_gnt0,
        input logic       exp_gnt1,
        input logic       exp_gnt2,
        input string      check_name
    );
        if (addr_o !== exp_addr)
            $fatal(1, "FAIL: %s - addr_o mismatch. Expected %h, got %h", check_name, exp_addr, addr_o);
        if (data_o !== exp_data)
            $fatal(1, "FAIL: %s - data_o mismatch. Expected %h, got %h", check_name, exp_data, data_o);
        if (stb_o !== exp_stb)
            $fatal(1, "FAIL: %s - stb_o mismatch. Expected %b, got %b", check_name, exp_stb, stb_o);
        if (we_o !== exp_we)
            $fatal(1, "FAIL: %s - we_o mismatch. Expected %b, got %b", check_name, exp_we, we_o);
        if (gnt0 !== exp_gnt0)
            $fatal(1, "FAIL: %s - gnt0 mismatch. Expected %b, got %b", check_name, exp_gnt0, gnt0);
        if (gnt1 !== exp_gnt1)
            $fatal(1, "FAIL: %s - gnt1 mismatch. Expected %b, got %b", check_name, exp_gnt1, gnt1);
        if (gnt2 !== exp_gnt2)
            $fatal(1, "FAIL: %s - gnt2 mismatch. Expected %b, got %b", check_name, exp_gnt2, gnt2);
    endtask

    // Task to check only grant signals (used when no master is granted)
    task automatic check_grants_only(
        input logic exp_gnt0,
        input logic exp_gnt1,
        input logic exp_gnt2,
        input string check_name
    );
        if (gnt0 !== exp_gnt0)
            $fatal(1, "FAIL: %s - gnt0 mismatch. Expected %b, got %b", check_name, exp_gnt0, gnt0);
        if (gnt1 !== exp_gnt1)
            $fatal(1, "FAIL: %s - gnt1 mismatch. Expected %b, got %b", check_name, exp_gnt1, gnt1);
        if (gnt2 !== exp_gnt2)
            $fatal(1, "FAIL: %s - gnt2 mismatch. Expected %b, got %b", check_name, exp_gnt2, gnt2);
    endtask

    // Task to check that at most one grant is asserted
    task automatic check_one_grant(input string check_name);
        int grant_count;
        grant_count = gnt0 + gnt1 + gnt2;
        if (grant_count > 1)
            $fatal(1, "FAIL: %s - Multiple grants asserted simultaneously: gnt0=%b gnt1=%b gnt2=%b",
                   check_name, gnt0, gnt1, gnt2);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        init_masters();

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: Reset state check
        // ============================================
        // After reset, all grants should be deasserted
        check_grants_only(1'b0, 1'b0, 1'b0, "Test1: Reset state");
        check_one_grant("Test1: Reset state");

        // ============================================
        // Test 2: Master 0 highest priority request
        // ============================================
        drive_master_and_wait_grant(0, 8'hAA, 8'h55, 1'b1, 1'b1);
        @(posedge clk);
        check_granted_outputs(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, "Test2: Master 0 granted");
        check_one_grant("Test2: Master 0 granted");

        // Deassert master 0 and wait for grant to be removed
        deassert_master(0);
        wait_grant_deassert(0);
        @(posedge clk);
        check_grants_only(1'b0, 1'b0, 1'b0, "Test2: Master 0 deasserted");
        check_one_grant("Test2: Master 0 deasserted");

        // ============================================
        // Test 3: Master 1 request when master 0 is idle
        // ============================================
        drive_master_and_wait_grant(1, 8'hBB, 8'h66, 1'b1, 1'b0);
        @(posedge clk);
        check_granted_outputs(8'hBB, 8'h66, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, "Test3: Master 1 granted");
        check_one_grant("Test3: Master 1 granted");

        deassert_master(1);
        wait_grant_deassert(1);
        @(posedge clk);
        check_grants_only(1'b0, 1'b0, 1'b0, "Test3: Master 1 deasserted");

        // ============================================
        // Test 4: Master 2 request when others idle
        // ============================================
        drive_master_and_wait_grant(2, 8'hCC, 8'h77, 1'b1, 1'b1);
        @(posedge clk);
        check_granted_outputs(8'hCC, 8'h77, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, "Test4: Master 2 granted");
        check_one_grant("Test4: Master 2 granted");

        deassert_master(2);
        wait_grant_deassert(2);
        @(posedge clk);
        check_grants_only(1'b0, 1'b0, 1'b0, "Test4: Master 2 deasserted");

        // ============================================
        // Test 5: Priority test - Master 0 preempts Master 1
        // ============================================
        // First, grant master 1
        drive_master_and_wait_grant(1, 8'h11, 8'h22, 1'b1, 1'b0);
        @(posedge clk);
        check_granted_outputs(8'h11, 8'h22, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, "Test5: Master 1 granted initially");

        // Now assert master 0 request while master 1 is still active
        // According to spec, arbiter remains in grant state as long as request is asserted.
        // Master 0 should NOT get grant until master 1 deasserts.
        addr0_i <= 8'h33; data0_i <= 8'h44; stb0_i <= 1'b1; we0_i <= 1'b1; req0 <= 1'b1;
        @(posedge clk);
        // Master 1 should still hold the grant
        check_granted_outputs(8'h11, 8'h22, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, "Test5: Master 1 still holds grant despite master 0 request");
        check_one_grant("Test5: Master 1 holds grant");

        // Deassert master 1
        deassert_master(1);
        wait_grant_deassert(1);
        @(posedge clk);
        // Now master 0 should get the grant.
        // The arbiter transitions from GNT_1 to REQ_2, then REQ_0, then GNT_0.
        // This may take multiple cycles.
        wait_grant_assert(0);
        @(posedge clk);
        check_granted_outputs(8'h33, 8'h44, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, "Test5: Master 0 granted after master 1 deasserts");
        check_one_grant("Test5: Master 0 granted");

        // Clean up
        deassert_master(0);
        wait_grant_deassert(0);
        @(posedge clk);

        // ============================================
        // Test 6: Priority test - Master 1 preempts Master 2
        // ============================================
        drive_master_and_wait_grant(2, 8'h55, 8'h66, 1'b1, 1'b1);
        @(posedge clk);
        check_granted_outputs(8'h55, 8'h66, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, "Test6: Master 2 granted initially");

        // Assert master 1 request
        addr1_i <= 8'h77; data1_i <= 8'h88; stb1_i <= 1'b1; we1_i <= 1'b0; req1 <= 1'b1;
        @(posedge clk);
        // Master 2 should still hold grant
        check_granted_outputs(8'h55, 8'h66, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, "Test6: Master 2 still holds grant");
        check_one_grant("Test6: Master 2 holds grant");

        // Deassert master 2
        deassert_master(2);
        wait_grant_deassert(2);
        @(posedge clk);
        // Arbiter goes from GNT_2 to REQ_0, then REQ_1, then GNT_1.
        wait_grant_assert(1);
        @(posedge clk);
        check_granted_outputs(8'h77, 8'h88, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, "Test6: Master 1 granted after master 2 deasserts");
        check_one_grant("Test6: Master 1 granted");

        deassert_master(1);
        wait_grant_deassert(1);
        @(posedge clk);

        // ============================================
        // Test 7: Round-robin behavior after grant completion
        // ============================================
        // After master 0 completes, arbiter should check master 1, then master 2
        drive_master_and_wait_grant(0, 8'hA0, 8'hB0, 1'b1, 1'b1);
        @(posedge clk);
        deassert_master(0);
        wait_grant_deassert(0);
        @(posedge clk);

        // Now request from master 1 should be granted next (if master 0 not requesting)
        drive_master_and_wait_grant(1, 8'hA1, 8'hB1, 1'b1, 1'b0);
        @(posedge clk);
        check_granted_outputs(8'hA1, 8'hB1, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, "Test7: Master 1 granted after master 0 completion");
        deassert_master(1);
        wait_grant_deassert(1);
        @(posedge clk);

        // Then master 2
        drive_master_and_wait_grant(2, 8'hA2, 8'hB2, 1'b1, 1'b1);
        @(posedge clk);
        check_granted_outputs(8'hA2, 8'hB2, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, "Test7: Master 2 granted after master 1 completion");
        deassert_master(2);
        wait_grant_deassert(2);
        @(posedge clk);

        // ============================================
        // Test 8: Simultaneous requests - highest priority wins
        // ============================================
        // Assert all three requests simultaneously
        addr0_i <= 8'hF0; data0_i <= 8'h0F; stb0_i <= 1'b1; we0_i <= 1'b1; req0 <= 1'b1;
        addr1_i <= 8'hE0; data1_i <= 8'h1E; stb1_i <= 1'b1; we1_i <= 1'b0; req1 <= 1'b1;
        addr2_i <= 8'hD0; data2_i <= 8'h2D; stb2_i <= 1'b1; we2_i <= 1'b1; req2 <= 1'b1;
        @(posedge clk);
        // Master 0 should win
        wait_grant_assert(0);
        @(posedge clk);
        check_granted_outputs(8'hF0, 8'h0F, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, "Test8: Master 0 wins simultaneous requests");
        check_one_grant("Test8: Master 0 wins");

        // Deassert master 0, master 1 should get grant next
        deassert_master(0);
        wait_grant_deassert(0);
        @(posedge clk);
        // Arbiter goes from GNT_0 to REQ_1, finds req1 active, goes to GNT_1
        wait_grant_assert(1);
        @(posedge clk);
        check_granted_outputs(8'hE0, 8'h1E, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, "Test8: Master 1 wins after master 0 deasserts");
        check_one_grant("Test8: Master 1 wins");

        // Deassert master 1, master 2 should get grant
        deassert_master(1);
        wait_grant_deassert(1);
        @(posedge clk);
        // Arbiter goes from GNT_1 to REQ_2, finds req2 active, goes to GNT_2
        wait_grant_assert(2);
        @(posedge clk);
        check_granted_outputs(8'hD0, 8'h2D, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, "Test8: Master 2 wins after master 1 deasserts");
        check_one_grant("Test8: Master 2 wins");

        deassert_master(2);
        wait_grant_deassert(2);
        @(posedge clk);

        // ============================================
        // Test 9: Grant held as long as request is asserted
        // ============================================
        drive_master_and_wait_grant(1, 8'hCA, 8'hFE, 1'b1, 1'b0);
        @(posedge clk);
        // Keep request asserted for multiple cycles
        repeat(5) begin
            @(posedge clk);
            check_granted_outputs(8'hCA, 8'hFE, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, "Test9: Grant held for multiple cycles");
            check_one_grant("Test9: Grant held");
        end
        deassert_master(1);
        wait_grant_deassert(1);
        @(posedge clk);

        // ============================================
        // Test 10: No request - outputs should be idle
        // ============================================
        // Ensure all requests are deasserted
        init_masters();
        @(posedge clk);
        @(posedge clk);
        // When no master is granted, only check that grants are deasserted
        check_grants_only(1'b0, 1'b0, 1'b0, "Test10: No requests - idle");
        check_one_grant("Test10: No requests");

        // ============================================
        // Test 11: Reset during active grant
        // ============================================
        drive_master_and_wait_grant(0, 8'hAB, 8'hCD, 1'b1, 1'b1);
        @(posedge clk);
        // Apply reset while grant is active
        rst <= 1'b1;
        @(posedge clk);
        // After reset, all grants should be deasserted
        check_grants_only(1'b0, 1'b0, 1'b0, "Test11: Reset during grant");
        check_one_grant("Test11: Reset during grant");
        // Deassert master 0 request while in reset
        deassert_master(0);
        rst <= 1'b0;
        @(posedge clk);
        // Verify grants remain deasserted after reset (no pending requests)
        check_grants_only(1'b0, 1'b0, 1'b0, "Test11: After reset deassertion");
        check_one_grant("Test11: After reset deassertion");

        // ============================================
        // Test 12: Write enable and strobe propagation
        // ============================================
        // Test with we=0, stb=1
        drive_master_and_wait_grant(2, 8'h10, 8'h20, 1'b1, 1'b0);
        @(posedge clk);
        check_granted_outputs(8'h10, 8'h20, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, "Test12: we=0 stb=1");
        deassert_master(2);
        wait_grant_deassert(2);
        @(posedge clk);

        // Test with we=1, stb=0 (should still propagate)
        drive_master_and_wait_grant(0, 8'h30, 8'h40, 1'b0, 1'b1);
        @(posedge clk);
        check_granted_outputs(8'h30, 8'h40, 1'b0, 1'b1, 1'b1, 1'b0, 1'b0, "Test12: we=1 stb=0");
        deassert_master(0);
        wait_grant_deassert(0);
        @(posedge clk);

        // ============================================
        // Test 13: Address and data propagation with various values
        // ============================================
        // Test all masters with different address/data combinations
        // Master 0
        drive_master_and_wait_grant(0, 8'hFF, 8'h00, 1'b1, 1'b1);
        @(posedge clk);
        check_granted_outputs(8'hFF, 8'h00, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, "Test13: Master 0 FF/00");
        deassert_master(0);
        wait_grant_deassert(0);
        @(posedge clk);

        // Master 1
        drive_master_and_wait_grant(1, 8'h00, 8'hFF, 1'b1, 1'b0);
        @(posedge clk);
        check_granted_outputs(8'h00, 8'hFF, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, "Test13: Master 1 00/FF");
        deassert_master(1);
        wait_grant_deassert(1);
        @(posedge clk);

        // Master 2
        drive_master_and_wait_grant(2, 8'hAA, 8'h55, 1'b1, 1'b1);
        @(posedge clk);
        check_granted_outputs(8'hAA, 8'h55, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, "Test13: Master 2 AA/55");
        deassert_master(2);
        wait_grant_deassert(2);
        @(posedge clk);

        // ============================================
        // Test 14: Back-to-back requests from same master
        // ============================================
        // Master 0 requests, completes, then requests again
        drive_master_and_wait_grant(0, 8'hC1, 8'hC2, 1'b1, 1'b1);
        @(posedge clk);
        check_granted_outputs(8'hC1, 8'hC2, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0, "Test14: Master 0 first request");
        deassert_master(0);
        wait_grant_deassert(0);
        @(posedge clk);
        @(posedge clk); // Extra cycle to ensure state machine advances

        drive_master_and_wait_grant(0, 8'hC3, 8'hC4, 1'b1, 1'b0);
        @(posedge clk);
        check_granted_outputs(8'hC3, 8'hC4, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, "Test14: Master 0 second request");
        deassert_master(0);
        wait_grant_deassert(0);
        @(posedge clk);

        // ============================================
        // Test 15: Request deassertion during grant cycle
        // ============================================
        // Assert request, wait for grant, then deassert in same cycle
        drive_master_and_wait_grant(1, 8'hD1, 8'hD2, 1'b1, 1'b1);
        @(posedge clk);
        // Deassert immediately
        deassert_master(1);
        wait_grant_deassert(1);
        @(posedge clk);
        // Grant should be removed. Only check grant signals.
        check_grants_only(1'b0, 1'b0, 1'b0, "Test15: Immediate deassertion");
        check_one_grant("Test15: Immediate deassertion");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
