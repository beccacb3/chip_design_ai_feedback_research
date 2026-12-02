`timescale 1ns/1ps

module tb_wishboneArb;

// DUT signals
logic clk;
logic rst;
logic [7:0] addr0_i, addr1_i, addr2_i;
logic [7:0] data0_i, data1_i, data2_i;
logic stb0_i, stb1_i, stb2_i;
logic we0_i, we1_i, we2_i;
logic req0, req1, req2;
logic gnt0, gnt1, gnt2;
logic [7:0] addr_o, data_o;
logic stb_o, we_o;

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

// DUT instantiation
wishboneArb dut (
    .clk(clk),
    .rst(rst),
    .addr0_i(addr0_i),
    .data0_i(data0_i),
    .stb0_i(stb0_i),
    .we0_i(we0_i),
    .req0(req0),
    .gnt0(gnt0),
    .addr1_i(addr1_i),
    .data1_i(data1_i),
    .stb1_i(stb1_i),
    .we1_i(we1_i),
    .req1(req1),
    .gnt1(gnt1),
    .addr2_i(addr2_i),
    .data2_i(data2_i),
    .stb2_i(stb2_i),
    .we2_i(we2_i),
    .req2(req2),
    .gnt2(gnt2),
    .addr_o(addr_o),
    .data_o(data_o),
    .stb_o(stb_o),
    .we_o(we_o)
);

// Testbench local variables
typedef enum logic [2:0] {
    REQ_0 = 3'b000,
    REQ_1 = 3'b001,
    REQ_2 = 3'b010,
    GNT_0 = 3'b011,
    GNT_1 = 3'b100,
    GNT_2 = 3'b101
} state_t;

state_t expected_state;
logic [7:0] expected_addr, expected_data;
logic expected_stb, expected_we;
logic [2:0] expected_gnt;

// Task to apply reset
task apply_reset();
    begin
        rst = 1;
        req0 = 0; req1 = 0; req2 = 0;
        addr0_i = 0; addr1_i = 0; addr2_i = 0;
        data0_i = 0; data1_i = 0; data2_i = 0;
        stb0_i = 0; stb1_i = 0; stb2_i = 0;
        we0_i = 0; we1_i = 0; we2_i = 0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    end
endtask

// Task to check outputs
task check_outputs(string msg);
    begin
        if (gnt0 !== expected_gnt[0] || gnt1 !== expected_gnt[1] || gnt2 !== expected_gnt[2]) begin
            $fatal(1, "FAIL: %s - Grant mismatch. Expected gnt0=%0d gnt1=%0d gnt2=%0d, got gnt0=%0d gnt1=%0d gnt2=%0d",
                   msg, expected_gnt[0], expected_gnt[1], expected_gnt[2], gnt0, gnt1, gnt2);
        end
        if (addr_o !== expected_addr) begin
            $fatal(1, "FAIL: %s - Address mismatch. Expected %0h, got %0h", msg, expected_addr, addr_o);
        end
        if (data_o !== expected_data) begin
            $fatal(1, "FAIL: %s - Data mismatch. Expected %0h, got %0h", msg, expected_data, data_o);
        end
        if (stb_o !== expected_stb) begin
            $fatal(1, "FAIL: %s - Strobe mismatch. Expected %0d, got %0d", msg, expected_stb, stb_o);
        end
        if (we_o !== expected_we) begin
            $fatal(1, "FAIL: %s - Write enable mismatch. Expected %0d, got %0d", msg, expected_we, we_o);
        end
    end
endtask

// Task to set master inputs
task set_master(input int master, input logic [7:0] addr, data, input logic stb, we, req);
    begin
        case (master)
            0: begin
                addr0_i = addr; data0_i = data; stb0_i = stb; we0_i = we; req0 = req;
            end
            1: begin
                addr1_i = addr; data1_i = data; stb1_i = stb; we1_i = we; req1 = req;
            end
            2: begin
                addr2_i = addr; data2_i = data; stb2_i = stb; we2_i = we; req2 = req;
            end
        endcase
    end
endtask

// Task to clear all requests
task clear_requests();
    begin
        req0 = 0; req1 = 0; req2 = 0;
    end
endtask

// Task to compute expected outputs based on state
task compute_expected();
    begin
        case (expected_state)
            GNT_0: begin
                expected_gnt = 3'b001;
                expected_addr = addr0_i;
                expected_data = data0_i;
                expected_stb = stb0_i;
                expected_we = we0_i;
            end
            GNT_1: begin
                expected_gnt = 3'b010;
                expected_addr = addr1_i;
                expected_data = data1_i;
                expected_stb = stb1_i;
                expected_we = we1_i;
            end
            GNT_2: begin
                expected_gnt = 3'b100;
                expected_addr = addr2_i;
                expected_data = data2_i;
                expected_stb = stb2_i;
                expected_we = we2_i;
            end
            default: begin
                expected_gnt = 3'b000;
                expected_addr = 8'h00;
                expected_data = 8'h00;
                expected_stb = 0;
                expected_we = 0;
            end
        endcase
    end
endtask

// Task to advance one clock and check
task advance_and_check(string msg);
    begin
        @(posedge clk);
        #1;
        compute_expected();
        check_outputs(msg);
    end
endtask

// Task to wait for grant assertion after request (2 clock edges)
task wait_for_grant(input int master, string msg);
    begin
        // First clock edge: transition from REQ to GNT state
        @(posedge clk);
        #1;
        // Second clock edge: grant output becomes visible
        @(posedge clk);
        #1;
        // Now check that grant is asserted
        case (master)
            0: begin
                if (gnt0 !== 1'b1) $fatal(1, "FAIL: %s - Master 0 not granted", msg);
            end
            1: begin
                if (gnt1 !== 1'b1) $fatal(1, "FAIL: %s - Master 1 not granted", msg);
            end
            2: begin
                if (gnt2 !== 1'b1) $fatal(1, "FAIL: %s - Master 2 not granted", msg);
            end
        endcase
    end
endtask

// Task to wait for grant deassertion after request release
task wait_for_release(input int master, string msg);
    begin
        // First clock edge: transition from GNT to REQ state
        @(posedge clk);
        #1;
        // Second clock edge: grant deasserted
        @(posedge clk);
        #1;
        // Check grant is deasserted
        case (master)
            0: begin
                if (gnt0 !== 1'b0) $fatal(1, "FAIL: %s - Master 0 still granted", msg);
            end
            1: begin
                if (gnt1 !== 1'b0) $fatal(1, "FAIL: %s - Master 1 still granted", msg);
            end
            2: begin
                if (gnt2 !== 1'b0) $fatal(1, "FAIL: %s - Master 2 still granted", msg);
            end
        endcase
    end
endtask

// Main test sequence
initial begin
    // Initialize all signals
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    
    // Test 1: Reset state
    apply_reset();
    expected_state = REQ_0;
    expected_gnt = 3'b000;
    expected_addr = 8'h00;
    expected_data = 8'h00;
    expected_stb = 0;
    expected_we = 0;
    check_outputs("After reset");
    
    // Test 2: No requests - should cycle through REQ states
    clear_requests();
    advance_and_check("No requests - REQ_0");
    expected_state = REQ_1;
    advance_and_check("No requests - REQ_1");
    expected_state = REQ_2;
    advance_and_check("No requests - REQ_2");
    expected_state = REQ_0;
    advance_and_check("No requests - back to REQ_0");
    
    // Test 3: Master 0 request (highest priority)
    set_master(0, 8'hAA, 8'h11, 1, 1, 1);
    wait_for_grant(0, "Master 0 granted");
    expected_state = GNT_0;
    compute_expected();
    check_outputs("Master 0 granted");
    
    // Test 4: Master 0 holds grant while request active
    advance_and_check("Master 0 holds grant");
    advance_and_check("Master 0 still holds grant");
    
    // Test 5: Master 0 releases request
    set_master(0, 8'hAA, 8'h11, 1, 1, 0);
    wait_for_release(0, "Master 0 releases");
    expected_state = REQ_1;
    compute_expected();
    check_outputs("Back to REQ_1");
    
    // Test 6: Master 1 request
    set_master(1, 8'hBB, 8'h22, 1, 0, 1);
    wait_for_grant(1, "Master 1 granted");
    expected_state = GNT_1;
    compute_expected();
    check_outputs("Master 1 granted");
    
    // Test 7: Master 1 holds grant
    advance_and_check("Master 1 holds grant");
    
    // Test 8: Master 1 releases
    set_master(1, 8'hBB, 8'h22, 1, 0, 0);
    wait_for_release(1, "Master 1 releases");
    expected_state = REQ_2;
    compute_expected();
    check_outputs("Back to REQ_2");
    
    // Test 9: Master 2 request
    set_master(2, 8'hCC, 8'h33, 1, 1, 1);
    wait_for_grant(2, "Master 2 granted");
    expected_state = GNT_2;
    compute_expected();
    check_outputs("Master 2 granted");
    
    // Test 10: Master 2 holds grant
    advance_and_check("Master 2 holds grant");
    
    // Test 11: Master 2 releases
    set_master(2, 8'hCC, 8'h33, 1, 1, 0);
    wait_for_release(2, "Master 2 releases");
    expected_state = REQ_0;
    compute_expected();
    check_outputs("Back to REQ_0");
    
    // Test 12: Priority - all masters request simultaneously
    set_master(0, 8'h01, 8'h10, 1, 1, 1);
    set_master(1, 8'h02, 8'h20, 1, 0, 1);
    set_master(2, 8'h03, 8'h30, 1, 1, 1);
    wait_for_grant(0, "Master 0 granted (priority)");
    expected_state = GNT_0;
    compute_expected();
    check_outputs("Master 0 granted (priority)");
    
    // Test 13: Master 0 releases, master 1 and 2 still request
    set_master(0, 8'h01, 8'h10, 1, 1, 0);
    wait_for_release(0, "Master 0 releases");
    expected_state = REQ_1;
    compute_expected();
    check_outputs("Move to REQ_1");
    wait_for_grant(1, "Master 1 granted");
    expected_state = GNT_1;
    compute_expected();
    check_outputs("Master 1 granted");
    
    // Test 14: Master 1 releases, master 2 still requests
    set_master(1, 8'h02, 8'h20, 1, 0, 0);
    wait_for_release(1, "Master 1 releases");
    expected_state = REQ_2;
    compute_expected();
    check_outputs("Move to REQ_2");
    wait_for_grant(2, "Master 2 granted");
    expected_state = GNT_2;
    compute_expected();
    check_outputs("Master 2 granted");
    
    // Test 15: Master 2 releases
    set_master(2, 8'h03, 8'h30, 1, 1, 0);
    wait_for_release(2, "Master 2 releases");
    expected_state = REQ_0;
    compute_expected();
    check_outputs("Back to REQ_0");
    
    // Test 16: Priority - master 2 requests, then master 0 requests
    set_master(2, 8'hAA, 8'h55, 1, 0, 1);
    wait_for_grant(2, "Master 2 granted");
    expected_state = GNT_2;
    compute_expected();
    check_outputs("Master 2 granted");
    
    // Master 0 requests while master 2 has grant
    set_master(0, 8'hBB, 8'h66, 1, 1, 1);
    advance_and_check("Master 0 requests during master 2 grant");
    // Master 2 should keep grant until it releases
    advance_and_check("Master 2 still holds grant");
    
    // Master 2 releases, master 0 should get grant
    set_master(2, 8'hAA, 8'h55, 1, 0, 0);
    wait_for_release(2, "Master 2 releases");
    expected_state = REQ_0;
    compute_expected();
    check_outputs("Move to REQ_0");
    wait_for_grant(0, "Master 0 granted");
    expected_state = GNT_0;
    compute_expected();
    check_outputs("Master 0 granted");
    
    // Test 17: Data and address propagation
    set_master(0, 8'hDE, 8'hAD, 1, 1, 1);
    advance_and_check("Master 0 with specific data");
    advance_and_check("Check data propagation");
    
    // Test 18: Strobe and write enable propagation
    set_master(0, 8'h12, 8'h34, 0, 0, 1);
    advance_and_check("Master 0 with stb=0, we=0");
    advance_and_check("Check stb/we propagation");
    
    // Test 19: Master 0 releases
    set_master(0, 8'h12, 8'h34, 0, 0, 0);
    wait_for_release(0, "Master 0 releases");
    expected_state = REQ_1;
    compute_expected();
    check_outputs("Back to REQ_1");
    
    // Test 20: Reset during operation
    set_master(1, 8'hFF, 8'h00, 1, 1, 1);
    wait_for_grant(1, "Master 1 granted");
    expected_state = GNT_1;
    compute_expected();
    check_outputs("Master 1 granted");
    
    // Apply reset
    rst = 1;
    @(posedge clk);
    #1;
    rst = 0;
    expected_state = REQ_0;
    expected_gnt = 3'b000;
    expected_addr = 8'h00;
    expected_data = 8'h00;
    expected_stb = 0;
    expected_we = 0;
    check_outputs("After reset during operation");
    
    // Test 21: Verify round-robin continues after reset
    clear_requests();
    advance_and_check("After reset - REQ_0");
    expected_state = REQ_1;
    advance_and_check("After reset - REQ_1");
    expected_state = REQ_2;
    advance_and_check("After reset - REQ_2");
    expected_state = REQ_0;
    advance_and_check("After reset - back to REQ_0");
    
    // Test 22: Multiple cycles with master 0
    set_master(0, 8'h01, 8'h02, 1, 1, 1);
    wait_for_grant(0, "Master 0 granted");
    expected_state = GNT_0;
    compute_expected();
    check_outputs("Master 0 granted");
    advance_and_check("Master 0 cycle 1");
    advance_and_check("Master 0 cycle 2");
    advance_and_check("Master 0 cycle 3");
    set_master(0, 8'h01, 8'h02, 1, 1, 0);
    wait_for_release(0, "Master 0 releases");
    expected_state = REQ_1;
    compute_expected();
    check_outputs("Back to REQ_1");
    
    // Test 23: Verify no grant when no request
    clear_requests();
    advance_and_check("No requests - no grant");
    expected_state = REQ_2;
    advance_and_check("No requests - REQ_2");
    expected_state = REQ_0;
    advance_and_check("No requests - REQ_0");
    
    // Test 24: Verify all masters can get grant in sequence
    set_master(0, 8'h10, 8'h20, 1, 1, 1);
    wait_for_grant(0, "Master 0 granted");
    expected_state = GNT_0;
    compute_expected();
    check_outputs("Master 0 granted");
    set_master(0, 8'h10, 8'h20, 1, 1, 0);
    wait_for_release(0, "Master 0 releases");
    expected_state = REQ_1;
    compute_expected();
    check_outputs("REQ_1");
    
    set_master(1, 8'h30, 8'h40, 1, 0, 1);
    wait_for_grant(1, "Master 1 granted");
    expected_state = GNT_1;
    compute_expected();
    check_outputs("Master 1 granted");
    set_master(1, 8'h30, 8'h40, 1, 0, 0);
    wait_for_release(1, "Master 1 releases");
    expected_state = REQ_2;
    compute_expected();
    check_outputs("REQ_2");
    
    set_master(2, 8'h50, 8'h60, 1, 1, 1);
    wait_for_grant(2, "Master 2 granted");
    expected_state = GNT_2;
    compute_expected();
    check_outputs("Master 2 granted");
    set_master(2, 8'h50, 8'h60, 1, 1, 0);
    wait_for_release(2, "Master 2 releases");
    expected_state = REQ_0;
    compute_expected();
    check_outputs("REQ_0");
    
    // Test 25: Verify grant deassertion when request deasserted
    set_master(0, 8'hAA, 8'hBB, 1, 1, 1);
    wait_for_grant(0, "Master 0 granted");
    expected_state = GNT_0;
    compute_expected();
    check_outputs("Master 0 granted");
    set_master(0, 8'hAA, 8'hBB, 1, 1, 0);
    wait_for_release(0, "Master 0 releases");
    expected_state = REQ_1;
    compute_expected();
    check_outputs("Grant deasserted");
    
    // Test 26: Verify output changes with input changes during grant
    set_master(1, 8'h11, 8'h22, 1, 1, 1);
    wait_for_grant(1, "Master 1 granted");
    expected_state = GNT_1;
    compute_expected();
    check_outputs("Master 1 granted");
    
    // Change inputs while granted
    set_master(1, 8'h33, 8'h44, 0, 0, 1);
    advance_and_check("Master 1 inputs changed");
    advance_and_check("Outputs should reflect new inputs");
    
    set_master(1, 8'h33, 8'h44, 0, 0, 0);
    wait_for_release(1, "Master 1 releases");
    expected_state = REQ_2;
    compute_expected();
    check_outputs("REQ_2");
    
    // Test 27: Verify all outputs are zero when no grant
    clear_requests();
    advance_and_check("No grant - all outputs zero");
    expected_state = REQ_0;
    advance_and_check("REQ_0");
    
    // Test 28: Verify priority with all requests and master 0 releases
    set_master(0, 8'h01, 8'h02, 1, 1, 1);
    set_master(1, 8'h03, 8'h04, 1, 0, 1);
    set_master(2, 8'h05, 8'h06, 1, 1, 1);
    wait_for_grant(0, "Master 0 granted");
    expected_state = GNT_0;
    compute_expected();
    check_outputs("Master 0 granted");
    
    set_master(0, 8'h01, 8'h02, 1, 1, 0);
    wait_for_release(0, "Master 0 releases");
    expected_state = REQ_1;
    compute_expected();
    check_outputs("REQ_1");
    wait_for_grant(1, "Master 1 granted");
    expected_state = GNT_1;
    compute_expected();
    check_outputs("Master 1 granted");
    
    set_master(1, 8'h03, 8'h04, 1, 0, 0);
    wait_for_release(1, "Master 1 releases");
    expected_state = REQ_2;
    compute_expected();
    check_outputs("REQ_2");
    wait_for_grant(2, "Master 2 granted");
    expected_state = GNT_2;
    compute_expected();
    check_outputs("Master 2 granted");
    
    set_master(2, 8'h05, 8'h06, 1, 1, 0);
    wait_for_release(2, "Master 2 releases");
    expected_state = REQ_0;
    compute_expected();
    check_outputs("REQ_0");
    
    // Test 29: Verify reset clears all grants
    set_master(0, 8'hFF, 8'hFF, 1, 1, 1);
    wait_for_grant(0, "Master 0 granted");
    expected_state = GNT_0;
    compute_expected();
    check_outputs("Master 0 granted");
    
    rst = 1;
    @(posedge clk);
    #1;
    rst = 0;
    expected_state = REQ_0;
    expected_gnt = 3'b000;
    expected_addr = 8'h00;
    expected_data = 8'h00;
    expected_stb = 0;
    expected_we = 0;
    check_outputs("Reset clears grants");
    
    // Test 30: Verify operation after reset
    clear_requests();
    advance_and_check("After reset - REQ_0");
    expected_state = REQ_1;
    advance_and_check("After reset - REQ_1");
    expected_state = REQ_2;
    advance_and_check("After reset - REQ_2");
    expected_state = REQ_0;
    advance_and_check("After reset - REQ_0");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
