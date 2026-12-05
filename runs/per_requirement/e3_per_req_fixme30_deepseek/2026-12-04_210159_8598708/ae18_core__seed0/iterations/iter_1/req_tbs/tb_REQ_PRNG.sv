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
    
    // Instruction opcodes (based on ae18 core instruction set)
    // MOVWF - Move WREG to file register
    localparam [15:0] MOVWF_OP = 16'h0080;
    // MOVF - Move file register to WREG (read operation)
    localparam [15:0] MOVF_OP = 16'h0100;
    // LFSR instruction opcode
    localparam [15:0] LFSR_OP = 16'h3E00;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test control
    integer errors = 0;
    logic [7:0] expected_prng;
    logic [7:0] read_value;
    logic [7:0] wreg_value;
    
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
    
    // Task: Wait for instruction fetch and provide instruction
    task fetch_instruction(input [15:0] instr);
        // Wait for instruction fetch strobe
        wait (iwb_stb_o === 1);
        // Provide instruction data
        iwb_dat_i = instr;
        @(posedge clk_i);
        iwb_ack_i = 1;
        @(posedge clk_i);
        iwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
    endtask
    
    // Task: Wait for data write cycle and complete it
    task complete_data_write();
        // Wait for data write strobe
        wait (dwb_stb_o === 1 && dwb_we_o === 1);
        @(posedge clk_i);
        dwb_ack_i = 1;
        @(posedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task: Wait for data read cycle and complete it
    task complete_data_read(output [7:0] data);
        // Wait for data read strobe
        wait (dwb_stb_o === 1 && dwb_we_o === 0);
        data = dwb_dat_o;
        @(posedge clk_i);
        dwb_ack_i = 1;
        @(posedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task: Write value to WREG using MOVLW instruction
    task write_wreg(input [7:0] value);
        // MOVLW instruction - Move literal to WREG
        // Opcode format: 0000 11xx xxxx xxxx (literal in lower 8 bits)
        fetch_instruction({8'h0C, value});
        // Wait for instruction execution
        repeat (2) @(posedge clk_i);
    endtask
    
    // Task: Write value to PRNG SFR using MOVWF instruction
    task write_prng(input [7:0] value);
        // First write value to WREG
        write_wreg(value);
        // MOVWF instruction - Move WREG to file register
        // Opcode format: 0000 0010 xxxx xxxx (file address in lower 8 bits)
        fetch_instruction({8'h02, aPRNG[7:0]});
        // Wait for data write cycle
        complete_data_write();
        // Wait for instruction execution
        repeat (2) @(posedge clk_i);
    endtask
    
    // Task: Read PRNG SFR using MOVF instruction
    task read_prng(output [7:0] data);
        // MOVF instruction - Move file register to WREG
        // Opcode format: 0000 0100 xxxx xxxx (file address in lower 8 bits)
        fetch_instruction({8'h04, aPRNG[7:0]});
        // Wait for data read cycle
        complete_data_read(data);
        // Wait for instruction execution
        repeat (2) @(posedge clk_i);
    endtask
    
    // Task: Execute LFSR instruction
    task execute_lfsr();
        fetch_instruction(LFSR_OP);
        // Wait for instruction execution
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
        read_prng(read_value);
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
        read_prng(read_value);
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
        
        // Write a seed value to PRNG
        write_prng(8'hA5);
        
        // Execute LFSR instruction
        execute_lfsr();
        
        // Read PRNG value
        read_prng(read_value);
        
        // Expected: PRNG should have shifted the seed
        expected = prng_shift(8'hA5);
        if (read_value !== expected) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG read mismatch: expected %h, got %h", expected, read_value);
        end
        
        // Test multiple shifts
        seed = read_value;
        repeat (3) begin
            execute_lfsr();
            read_prng(read_value);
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
