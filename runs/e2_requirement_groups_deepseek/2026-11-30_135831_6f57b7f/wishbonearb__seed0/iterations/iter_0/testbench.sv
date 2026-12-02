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

// Testbench local signals
logic [7:0] expected_addr, expected_data;
logic expected_stb, expected_we;
logic [1:0] expected_muxSel;
logic [2:0] expected_state;

// Task to apply reset
task apply_reset();
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
endtask

// Task to check reset state
task check_reset_state(input string scenario);
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: %s - grants not deasserted after reset", scenario);
    end
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: %s - outputs not zero after reset", scenario);
    end
endtask

// Task to set master inputs
task set_master0(input [7:0] addr, input [7:0] data, input stb, input we);
    addr0_i = addr; data0_i = data; stb0_i = stb; we0_i = we;
endtask

task set_master1(input [7:0] addr, input [7:0] data, input stb, input we);
    addr1_i = addr; data1_i = data; stb1_i = stb; we1_i = we;
endtask

task set_master2(input [7:0] addr, input [7:0] data, input stb, input we);
    addr2_i = addr; data2_i = data; stb2_i = stb; we2_i = we;
endtask

// Task to check outputs for a given master
task check_outputs(input [1:0] master, input string scenario);
    case (master)
        2'b00: begin
            expected_addr = addr0_i;
            expected_data = data0_i;
            expected_stb = stb0_i;
            expected_we = we0_i;
        end
        2'b01: begin
            expected_addr = addr1_i;
            expected_data = data1_i;
            expected_stb = stb1_i;
            expected_we = we1_i;
        end
        2'b10: begin
            expected_addr = addr2_i;
            expected_data = data2_i;
            expected_stb = stb2_i;
            expected_we = we2_i;
        end
        default: begin
            $fatal(1, "Invalid master select in check_outputs");
        end
    endcase
    
    if (addr_o !== expected_addr) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER%d] FAIL: %s - addr mismatch, expected %02h got %02h", master, scenario, expected_addr, addr_o);
    end
    if (data_o !== expected_data) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER%d] FAIL: %s - data mismatch, expected %02h got %02h", master, scenario, expected_data, data_o);
    end
    if (stb_o !== expected_stb) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER%d] FAIL: %s - stb mismatch, expected %0b got %0b", master, scenario, expected_stb, stb_o);
    end
    if (we_o !== expected_we) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER%d] FAIL: %s - we mismatch, expected %0b got %0b", master, scenario, expected_we, we_o);
    end
endtask

// Task to check grant signals
task check_grants(input [1:0] granted_master, input string scenario);
    case (granted_master)
        2'b00: begin
            if (gnt0 !== 1 || gnt1 !== 0 || gnt2 !== 0) begin
                $fatal(1, "[REQ_GRANT_MASTER0] FAIL: %s - incorrect grant signals", scenario);
            end
        end
        2'b01: begin
            if (gnt0 !== 0 || gnt1 !== 1 || gnt2 !== 0) begin
                $fatal(1, "[REQ_GRANT_MASTER1] FAIL: %s - incorrect grant signals", scenario);
            end
        end
        2'b10: begin
            if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 1) begin
                $fatal(1, "[REQ_GRANT_MASTER2] FAIL: %s - incorrect grant signals", scenario);
            end
        end
        default: begin
            if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
                $fatal(1, "FAIL: %s - expected no grants", scenario);
            end
        end
    endcase
endtask

// Test sequence
initial begin
    // Initialize all signals
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    
    // Test 1: Reset behavior
    apply_reset();
    check_reset_state("reset_active");
    
    // Test 2: Reset with master0 request
    apply_reset();
    req0 = 1;
    @(posedge clk);
    #1;
    check_reset_state("reset_active_with_master0_request");
    req0 = 0;
    
    // Test 3: Reset with master1 request
    apply_reset();
    req1 = 1;
    @(posedge clk);
    #1;
    check_reset_state("reset_active_with_master1_request");
    req1 = 0;
    
    // Test 4: Reset with master2 request
    apply_reset();
    req2 = 1;
    @(posedge clk);
    #1;
    check_reset_state("reset_active_with_master2_request");
    req2 = 0;
    
    // Test 5: REQ_0 with req0 active
    apply_reset();
    req0 = 1;
    set_master0(8'hAA, 8'h55, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "req0_active_in_req0");
    check_outputs(2'b00, "req0_active_in_req0");
    req0 = 0;
    
    // Test 6: REQ_0 with req0 inactive
    apply_reset();
    req0 = 0;
    req1 = 1;
    set_master1(8'hBB, 8'h66, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b01, "req0_inactive_in_req0");
    check_outputs(2'b01, "req0_inactive_in_req0");
    req1 = 0;
    
    // Test 7: REQ_1 with req1 active
    apply_reset();
    req0 = 0;
    req1 = 1;
    set_master1(8'hCC, 8'h77, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b01, "req1_active_in_req1");
    check_outputs(2'b01, "req1_active_in_req1");
    req1 = 0;
    
    // Test 8: REQ_1 with req1 inactive
    apply_reset();
    req0 = 0;
    req1 = 0;
    req2 = 1;
    set_master2(8'hDD, 8'h88, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b10, "req1_inactive_in_req1");
    check_outputs(2'b10, "req1_inactive_in_req1");
    req2 = 0;
    
    // Test 9: REQ_2 with req2 active
    apply_reset();
    req0 = 0;
    req1 = 0;
    req2 = 1;
    set_master2(8'hEE, 8'h99, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b10, "req2_active_in_req2");
    check_outputs(2'b10, "req2_active_in_req2");
    req2 = 0;
    
    // Test 10: REQ_2 with req2 inactive (wrap to REQ_0)
    apply_reset();
    req0 = 1;
    set_master0(8'hFF, 8'hAA, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b00, "req2_inactive_in_req2");
    check_outputs(2'b00, "req2_inactive_in_req2");
    req0 = 0;
    
    // Test 11: All masters requesting
    apply_reset();
    req0 = 1; req1 = 1; req2 = 1;
    set_master0(8'h11, 8'h22, 1, 1);
    set_master1(8'h33, 8'h44, 1, 0);
    set_master2(8'h55, 8'h66, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "all_masters_requesting");
    check_outputs(2'b00, "all_masters_requesting");
    req0 = 0;
    
    // Test 12: No master requesting
    apply_reset();
    req0 = 0; req1 = 0; req2 = 0;
    @(posedge clk);
    #1;
    check_grants(2'b11, "no_master_requesting");
    
    // Test 13: Master0 grant retention under contention
    apply_reset();
    req0 = 1; req1 = 1; req2 = 1;
    set_master0(8'h12, 8'h34, 1, 1);
    set_master1(8'h56, 8'h78, 1, 0);
    set_master2(8'h9A, 8'hBC, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "grant_retention_under_contention");
    check_outputs(2'b00, "grant_retention_under_contention");
    // Keep req0 high, check still granted
    @(posedge clk);
    #1;
    check_grants(2'b00, "grant_retention_under_contention");
    check_outputs(2'b00, "grant_retention_under_contention");
    req0 = 0;
    
    // Test 14: Master0 grant release
    apply_reset();
    req0 = 1;
    set_master0(8'hAB, 8'hCD, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "grant_release");
    check_outputs(2'b00, "grant_release");
    req0 = 0;
    req1 = 1;
    set_master1(8'hEF, 8'h01, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b01, "grant_release");
    check_outputs(2'b01, "grant_release");
    req1 = 0;
    
    // Test 15: Master1 grant retention under contention
    apply_reset();
    req0 = 0; req1 = 1; req2 = 1;
    set_master1(8'h23, 8'h45, 1, 1);
    set_master2(8'h67, 8'h89, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b01, "grant_retention_under_contention");
    check_outputs(2'b01, "grant_retention_under_contention");
    @(posedge clk);
    #1;
    check_grants(2'b01, "grant_retention_under_contention");
    check_outputs(2'b01, "grant_retention_under_contention");
    req1 = 0;
    
    // Test 16: Master1 grant release
    apply_reset();
    req1 = 1;
    set_master1(8'h34, 8'h56, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b01, "grant_release");
    check_outputs(2'b01, "grant_release");
    req1 = 0;
    req2 = 1;
    set_master2(8'h78, 8'h9A, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b10, "grant_release");
    check_outputs(2'b10, "grant_release");
    req2 = 0;
    
    // Test 17: Master2 grant retention under contention
    apply_reset();
    req0 = 1; req1 = 0; req2 = 1;
    set_master0(8'h45, 8'h67, 1, 0);
    set_master2(8'h89, 8'hAB, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "grant_retention_under_contention");
    check_outputs(2'b00, "grant_retention_under_contention");
    req0 = 0;
    @(posedge clk);
    #1;
    check_grants(2'b10, "grant_retention_under_contention");
    check_outputs(2'b10, "grant_retention_under_contention");
    @(posedge clk);
    #1;
    check_grants(2'b10, "grant_retention_under_contention");
    check_outputs(2'b10, "grant_retention_under_contention");
    req2 = 0;
    
    // Test 18: Master2 grant release
    apply_reset();
    req2 = 1;
    set_master2(8'h56, 8'h78, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b10, "grant_release");
    check_outputs(2'b10, "grant_release");
    req2 = 0;
    req0 = 1;
    set_master0(8'h9A, 8'hBC, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b00, "grant_release");
    check_outputs(2'b00, "grant_release");
    req0 = 0;
    
    // Test 19: Mux selects master0 with strobe
    apply_reset();
    req0 = 1;
    set_master0(8'h67, 8'h89, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b00, "mux_selects_master0_with_strobe");
    check_outputs(2'b00, "mux_selects_master0_with_strobe");
    req0 = 0;
    
    // Test 20: Mux selects master0 write
    apply_reset();
    req0 = 1;
    set_master0(8'h78, 8'h9A, 0, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "mux_selects_master0_write");
    check_outputs(2'b00, "mux_selects_master0_write");
    req0 = 0;
    
    // Test 21: Distinct master data
    apply_reset();
    req0 = 1;
    set_master0(8'h89, 8'hAB, 1, 1);
    set_master1(8'h9A, 8'hBC, 0, 0);
    set_master2(8'hAB, 8'hCD, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b00, "distinct_master_data");
    check_outputs(2'b00, "distinct_master_data");
    req0 = 0;
    
    // Test 22: Mux selects master1 with strobe
    apply_reset();
    req0 = 0; req1 = 1;
    set_master1(8'hBC, 8'hDE, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b01, "mux_selects_master1_with_strobe");
    check_outputs(2'b01, "mux_selects_master1_with_strobe");
    req1 = 0;
    
    // Test 23: Mux selects master1 write
    apply_reset();
    req0 = 0; req1 = 1;
    set_master1(8'hCD, 8'hEF, 0, 1);
    @(posedge clk);
    #1;
    check_grants(2'b01, "mux_selects_master1_write");
    check_outputs(2'b01, "mux_selects_master1_write");
    req1 = 0;
    
    // Test 24: Mux selects master2 with strobe
    apply_reset();
    req0 = 0; req1 = 0; req2 = 1;
    set_master2(8'hDE, 8'hF0, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b10, "mux_selects_master2_with_strobe");
    check_outputs(2'b10, "mux_selects_master2_with_strobe");
    req2 = 0;
    
    // Test 25: Mux selects master2 write
    apply_reset();
    req0 = 0; req1 = 0; req2 = 1;
    set_master2(8'hEF, 8'h01, 0, 1);
    @(posedge clk);
    #1;
    check_grants(2'b10, "mux_selects_master2_write");
    check_outputs(2'b10, "mux_selects_master2_write");
    req2 = 0;
    
    // Test 26: Grant acquisition for master0
    apply_reset();
    req0 = 1;
    set_master0(8'hF0, 8'h12, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "grant_acquisition");
    check_outputs(2'b00, "grant_acquisition");
    req0 = 0;
    
    // Test 27: Grant acquisition for master1
    apply_reset();
    req0 = 0; req1 = 1;
    set_master1(8'h01, 8'h23, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b01, "grant_acquisition");
    check_outputs(2'b01, "grant_acquisition");
    req1 = 0;
    
    // Test 28: Grant acquisition for master2
    apply_reset();
    req0 = 0; req1 = 0; req2 = 1;
    set_master2(8'h12, 8'h34, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b10, "grant_acquisition");
    check_outputs(2'b10, "grant_acquisition");
    req2 = 0;
    
    // Test 29: Master0 granted with request held
    apply_reset();
    req0 = 1;
    set_master0(8'h23, 8'h45, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "master0_granted_with_request");
    check_outputs(2'b00, "master0_granted_with_request");
    @(posedge clk);
    #1;
    check_grants(2'b00, "master0_granted_with_request");
    check_outputs(2'b00, "master0_granted_with_request");
    req0 = 0;
    
    // Test 30: Master0 granted request released
    apply_reset();
    req0 = 1;
    set_master0(8'h34, 8'h56, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "master0_granted_request_released");
    check_outputs(2'b00, "master0_granted_request_released");
    req0 = 0;
    @(posedge clk);
    #1;
    check_grants(2'b11, "master0_granted_request_released");
    
    // Test 31: Master1 granted with request held
    apply_reset();
    req0 = 0; req1 = 1;
    set_master1(8'h45, 8'h67, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b01, "master1_granted_with_request");
    check_outputs(2'b01, "master1_granted_with_request");
    @(posedge clk);
    #1;
    check_grants(2'b01, "master1_granted_with_request");
    check_outputs(2'b01, "master1_granted_with_request");
    req1 = 0;
    
    // Test 32: Master1 granted request released
    apply_reset();
    req0 = 0; req1 = 1;
    set_master1(8'h56, 8'h78, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b01, "master1_granted_request_released");
    check_outputs(2'b01, "master1_granted_request_released");
    req1 = 0;
    @(posedge clk);
    #1;
    check_grants(2'b11, "master1_granted_request_released");
    
    // Test 33: Master2 granted with request held
    apply_reset();
    req0 = 0; req1 = 0; req2 = 1;
    set_master2(8'h67, 8'h89, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b10, "master2_granted_with_request");
    check_outputs(2'b10, "master2_granted_with_request");
    @(posedge clk);
    #1;
    check_grants(2'b10, "master2_granted_with_request");
    check_outputs(2'b10, "master2_granted_with_request");
    req2 = 0;
    
    // Test 34: Master2 granted request released
    apply_reset();
    req0 = 0; req1 = 0; req2 = 1;
    set_master2(8'h78, 8'h9A, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b10, "master2_granted_request_released");
    check_outputs(2'b10, "master2_granted_request_released");
    req2 = 0;
    @(posedge clk);
    #1;
    check_grants(2'b11, "master2_granted_request_released");
    
    // Test 35: Round-robin sequence
    apply_reset();
    // Master0 request
    req0 = 1;
    set_master0(8'h89, 8'hAB, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b00, "round_robin_sequence");
    check_outputs(2'b00, "round_robin_sequence");
    req0 = 0;
    // Master1 request
    req1 = 1;
    set_master1(8'h9A, 8'hBC, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b01, "round_robin_sequence");
    check_outputs(2'b01, "round_robin_sequence");
    req1 = 0;
    // Master2 request
    req2 = 1;
    set_master2(8'hAB, 8'hCD, 1, 1);
    @(posedge clk);
    #1;
    check_grants(2'b10, "round_robin_sequence");
    check_outputs(2'b10, "round_robin_sequence");
    req2 = 0;
    // Back to master0
    req0 = 1;
    set_master0(8'hBC, 8'hDE, 1, 0);
    @(posedge clk);
    #1;
    check_grants(2'b00, "round_robin_sequence");
    check_outputs(2'b00, "round_robin_sequence");
    req0 = 0;
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
