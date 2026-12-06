`timescale 1ns/1ps

module tb_REQ_PRNG;
    // DUT interface signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [19:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [11:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(20),
        .DSIZ(12),
        .WSIZ(16)
    ) dut (
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Testbench local parameters
    localparam [15:0] aPRNG = 16'hFFD4;
    localparam [15:0] aWDTCON = 16'hFFD1;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aWREG = 16'hFFE8;
    
    // PRNG opcode (LFSR instruction)
    localparam [15:0] LFSR_OPCODE = 16'h3E00; // Example opcode for LFSR
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test control
    integer errors = 0;
    logic [7:0] expected_prng;
    logic [7:0] read_value;
    
    // Task: Reset DUT
    task reset_dut();
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (2) @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask
    
    // Task: Wait for instruction fetch
    task wait_for_ifetch();
        // Wait for strobe
        wait (iwb_stb_o === 1);
        // Provide instruction
        @(posedge clk_i);
        iwb_ack_i = 1;
        @(posedge clk_i);
        iwb_ack_i = 0;
    endtask
    
    // Task: Write to SFR
    task write_sfr(input [15:0] addr, input [7:0] data);
        // Wait for data write cycle
        wait (dwb_stb_o === 1 && dwb_we_o === 1);
        if (dwb_adr_o !== addr[11:0]) begin
            $fatal(1, "FAIL: [REQ_PRNG] Write address mismatch: expected %h, got %h", addr[11:0], dwb_adr_o);
        end
        dwb_dat_i = data;
        @(posedge clk_i);
        dwb_ack_i = 1;
        @(posedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task: Read from SFR
    task read_sfr(input [15:0] addr, output [7:0] data);
        // Wait for data read cycle
        wait (dwb_stb_o === 1 && dwb_we_o === 0);
        if (dwb_adr_o !== addr[11:0]) begin
            $fatal(1, "FAIL: [REQ_PRNG] Read address mismatch: expected %h, got %h", addr[11:0], dwb_adr_o);
        end
        @(posedge clk_i);
        dwb_ack_i = 1;
        data = dwb_dat_o;
        @(posedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task: Execute LFSR instruction
    task execute_lfsr();
        // Provide LFSR instruction
        iwb_dat_i = LFSR_OPCODE;
        wait_for_ifetch();
        // Wait for execution to complete
        repeat (3) @(posedge clk_i);
    endtask
    
    // PRNG shift function (XOR feedback)
    function [7:0] prng_shift(input [7:0] current);
        logic feedback;
        feedback = current[7] ^ current[5] ^ current[4] ^ current[3];
        prng_shift = {current[6:0], feedback};
    endfunction
    
    // Test 1: prng_reset_asserted
    task test_prng_reset_asserted();
        $display("INFO: [REQ_PRNG] Testing prng_reset_asserted");
        reset_dut();
        // After reset, PRNG should be 0
        read_sfr(aPRNG, read_value);
        if (read_value !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG not reset to 0, got %h", read_value);
        end
        $display("INFO: [REQ_PRNG] prng_reset_asserted passed");
    endtask
    
    // Test 2: prng_operating_zero_state
    task test_prng_operating_zero_state();
        $display("INFO: [REQ_PRNG] Testing prng_operating_zero_state");
        reset_dut();
        // Execute LFSR instruction with PRNG at 0
        execute_lfsr();
        // Read PRNG value
        read_sfr(aPRNG, read_value);
        // PRNG should remain 0 (shifting zeros)
        if (read_value !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG not zero after LFSR from zero state, got %h", read_value);
        end
        $display("INFO: [REQ_PRNG] prng_operating_zero_state passed");
    endtask
    
    // Test 3: read_prng
    task test_read_prng();
        logic [7:0] seed;
        logic [7:0] expected;
        $display("INFO: [REQ_PRNG] Testing read_prng");
        reset_dut();
        
        // Write a seed value to PRNG via WREG then LFSR
        // First write seed to WREG
        write_sfr(aWREG, 8'hA5);
        // Execute LFSR instruction
        execute_lfsr();
        // Read PRNG value
        read_sfr(aPRNG, read_value);
        
        // Expected: PRNG should have shifted the seed
        expected = prng_shift(8'hA5);
        if (read_value !== expected) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG read mismatch: expected %h, got %h", expected, read_value);
        end
        
        // Test multiple shifts
        seed = read_value;
        repeat (3) begin
            execute_lfsr();
            read_sfr(aPRNG, read_value);
            expected = prng_shift(seed);
            if (read_value !== expected) begin
                $fatal(1, "FAIL: [REQ_PRNG] PRNG read mismatch after shift: expected %h, got %h", expected, read_value);
            end
            seed = read_value;
        end
        
        $display("INFO: [REQ_PRNG] read_prng passed");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst_i = 0;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Run tests
        test_prng_reset_asserted();
        test_prng_operating_zero_state();
        test_read_prng();
        
        // All tests passed
        $display("PASS: [REQ_PRNG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_PRNG] Testbench timeout");
    end
    
endmodule
