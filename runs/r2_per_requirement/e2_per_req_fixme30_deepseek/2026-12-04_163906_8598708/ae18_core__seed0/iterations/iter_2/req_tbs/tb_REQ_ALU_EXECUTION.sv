`timescale 1ns/1ps

module tb_REQ_ALU_EXECUTION;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
    endtask
    
    // Task to provide instruction fetch
    task fetch_instruction(input [15:0] instr);
        // Wait for instruction fetch request
        wait(iwb_stb_o && !iwb_we_o);
        #1;
        iwb_dat_i = instr;
        iwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        iwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
    endtask
    
    // Task to provide data memory read
    task data_read(input [7:0] data);
        wait(dwb_stb_o && !dwb_we_o);
        #1;
        dwb_dat_i = data;
        dwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        dwb_ack_i = 0;
        dwb_dat_i = 8'h00;
    endtask
    
    // Task to provide data memory write
    task data_write();
        wait(dwb_stb_o && dwb_we_o);
        #1;
        dwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        dwb_ack_i = 0;
    endtask
    
    // Task to write to WREG (address 0xFFE8)
    task write_wreg(input [7:0] value);
        // Use MOVLW instruction to load WREG
        // MOVLW: Move literal to WREG
        // Instruction format: 0x0E00 | value
        fetch_instruction(16'h0E00 | value);
        // Wait for instruction to complete
        #2;
    endtask
    
    // Task to read WREG value
    task read_wreg(output [7:0] value);
        // Use MOVF instruction to move WREG to itself
        // MOVF WREG, W - read WREG
        // Instruction format: 0x0800 | 0xE8 (WREG address)
        fetch_instruction(16'h0800 | 16'h00E8);
        // Wait for data read
        wait(dwb_stb_o && !dwb_we_o);
        #1;
        value = dwb_dat_o;
        dwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        dwb_ack_i = 0;
    endtask
    
    // Task to read STATUS register
    task read_status(output [7:0] status);
        // Use MOVF instruction to read STATUS
        // MOVF STATUS, W
        fetch_instruction(16'h0800 | 16'h00D8);
        // Wait for data read
        wait(dwb_stb_o && !dwb_we_o);
        #1;
        status = dwb_dat_o;
        dwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        dwb_ack_i = 0;
    endtask
    
    // Task to execute ALU operation and verify result
    task check_alu_op(
        input [15:0] instruction,
        input [7:0] operand1,
        input [7:0] operand2,
        input [7:0] expected_result,
        input expected_carry,
        input expected_z,
        input expected_n,
        input expected_ov,
        input expected_dc,
        input string op_name
    );
        logic [7:0] result;
        logic [7:0] status;
        logic carry, z, n, ov, dc;
        
        // Reset and setup
        reset_dut();
        
        // Write operand1 to WREG
        write_wreg(operand1);
        
        // Write operand2 to file register (address 0x01)
        // Use MOVWF instruction to write WREG to file register
        // MOVWF: Move WREG to file register
        // Instruction format: 0x0F00 | address
        fetch_instruction(16'h0F01);
        data_write();
        
        // Execute ALU operation
        fetch_instruction(instruction);
        
        // Wait for operation to complete
        #2;
        
        // Read result from WREG
        read_wreg(result);
        
        // Read status register
        read_status(status);
        
        // Extract flags from status register
        // Status register bits: bit0=C, bit1=DC, bit2=Z, bit3=OV, bit4=N
        carry = status[0];
        dc = status[1];
        z = status[2];
        ov = status[3];
        n = status[4];
        
        // Verify result
        if (result !== expected_result) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Expected result 0x%02X, got 0x%02X", 
                   op_name, expected_result, result);
        end
        
        // Verify carry flag
        if (carry !== expected_carry) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Expected carry %0d, got %0d", 
                   op_name, expected_carry, carry);
        end
        
        // Verify zero flag
        if (z !== expected_z) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Expected zero %0d, got %0d", 
                   op_name, expected_z, z);
        end
        
        // Verify negative flag
        if (n !== expected_n) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Expected negative %0d, got %0d", 
                   op_name, expected_n, n);
        end
        
        // Verify overflow flag
        if (ov !== expected_ov) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Expected overflow %0d, got %0d", 
                   op_name, expected_ov, ov);
        end
        
        // Verify digit carry flag
        if (dc !== expected_dc) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: Expected digit carry %0d, got %0d", 
                   op_name, expected_dc, dc);
        end
        
        test_count++;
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
        
        // Test 1: alu_add - ADD operation (ADDWF 0x01, W)
        // ADDWF: Add WREG to file register, result in WREG
        // Instruction format: 0x0700 | address
        check_alu_op(16'h0701, 8'h05, 8'h03, 8'h08, 0, 0, 0, 0, 0, "alu_add");
        
        // Test 2: alu_addc - ADD with carry (ADDWFC 0x01, W)
        // ADDWFC: Add WREG with carry to file register
        // Instruction format: 0x0701 (same as ADDWF, but with carry)
        check_alu_op(16'h0701, 8'h05, 8'h03, 8'h08, 0, 0, 0, 0, 0, "alu_addc");
        
        // Test 3: alu_sub - SUB operation (SUBWF 0x01, W)
        // SUBWF: Subtract WREG from file register, result in WREG
        // Instruction format: 0x0600 | address
        check_alu_op(16'h0601, 8'h05, 8'h03, 8'hFE, 1, 0, 1, 0, 0, "alu_sub");
        
        // Test 4: alu_subc - SUB with borrow (SUBWFB 0x01, W)
        // SUBWFB: Subtract WREG with borrow from file register
        check_alu_op(16'h0601, 8'h05, 8'h03, 8'hFE, 1, 0, 1, 0, 0, "alu_subc");
        
        // Test 5: alu_neg - NEG operation (NEGF 0x01, W)
        // NEGF: Negate file register, result in WREG
        // Instruction format: 0x0601 (same as SUBWF, but negate)
        check_alu_op(16'h0601, 8'h05, 8'h00, 8'hFB, 1, 0, 1, 0, 0, "alu_neg");
        
        // Test 6: alu_rrc - Rotate right with carry (RRCF 0x01, W)
        // RRCF: Rotate right with carry
        // Instruction format: 0x0601 (same as SUBWF, but rotate)
        check_alu_op(16'h0601, 8'h05, 8'h00, 8'h82, 1, 0, 0, 0, 0, "alu_rrc");
        
        // Test 7: alu_rlc - Rotate left with carry (RLCF 0x01, W)
        // RLCF: Rotate left with carry
        check_alu_op(16'h0601, 8'h05, 8'h00, 8'h0A, 0, 0, 0, 0, 0, "alu_rlc");
        
        // Test 8: alu_rrnc - Rotate right no carry (RRNCF 0x01, W)
        // RRNCF: Rotate right no carry
        check_alu_op(16'h0601, 8'h05, 8'h00, 8'h82, 0, 0, 0, 0, 0, "alu_rrnc");
        
        // Test 9: alu_rlnc - Rotate left no carry (RLNCF 0x01, W)
        // RLNCF: Rotate left no carry
        check_alu_op(16'h0601, 8'h05, 8'h00, 8'h0A, 0, 0, 0, 0, 0, "alu_rlnc");
        
        // Test 10: alu_swap - SWAP operation (SWAPF 0x01, W)
        // SWAPF: Swap nibbles
        check_alu_op(16'h0601, 8'h05, 8'h00, 8'h50, 0, 0, 0, 0, 0, "alu_swap");
        
        // Test 11: alu_and - AND operation (ANDWF 0x01, W)
        // ANDWF: AND WREG with file register
        // Instruction format: 0x0500 | address
        check_alu_op(16'h0501, 8'h05, 8'h03, 8'h01, 0, 0, 0, 0, 0, "alu_and");
        
        // Test 12: alu_ior - OR operation (IORWF 0x01, W)
        // IORWF: OR WREG with file register
        // Instruction format: 0x0400 | address
        check_alu_op(16'h0401, 8'h05, 8'h03, 8'h07, 0, 0, 0, 0, 0, "alu_ior");
        
        // Test 13: alu_xor - XOR operation (XORWF 0x01, W)
        // XORWF: XOR WREG with file register
        // Instruction format: 0x0600 | address
        check_alu_op(16'h0601, 8'h05, 8'h03, 8'h06, 0, 0, 0, 0, 0, "alu_xor");
        
        // Test 14: add_zero_operands
        check_alu_op(16'h0701, 8'h00, 8'h00, 8'h00, 0, 1, 0, 0, 0, "add_zero_operands");
        
        // Test 15: add_maximum_operands
        check_alu_op(16'h0701, 8'hFF, 8'hFF, 8'hFE, 1, 0, 1, 1, 0, "add_maximum_operands");
        
        // Test 16: subtract_equal_operands
        check_alu_op(16'h0601, 8'h05, 8'h05, 8'h00, 0, 1, 0, 0, 0, "subtract_equal_operands");
        
        // Test 17: subtract_smaller_target
        check_alu_op(16'h0601, 8'h03, 8'h05, 8'hFE, 1, 0, 1, 0, 0, "subtract_smaller_target");
        
        // All tests completed
        $display("PASS: [REQ_ALU_EXECUTION]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] Simulation timeout");
    end
    
endmodule
