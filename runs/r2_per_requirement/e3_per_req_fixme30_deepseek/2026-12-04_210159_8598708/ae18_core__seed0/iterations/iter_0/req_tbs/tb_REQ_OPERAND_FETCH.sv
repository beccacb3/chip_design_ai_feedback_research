`timescale 1ns/1ps

module tb_REQ_OPERAND_FETCH;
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
    
    // Task: Reset DUT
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
    
    // Task: Wait for instruction fetch
    task wait_for_ifetch();
        // Wait for strobe
        wait(iwb_stb_o == 1);
        // Provide instruction
        @(posedge clk_i);
        #1;
        iwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        iwb_ack_i = 0;
    endtask
    
    // Task: Wait for data memory access
    task wait_for_dmem(output logic [DSIZ-1:0] addr, output logic we, output logic [7:0] wdata);
        // Wait for data strobe
        wait(dwb_stb_o == 1);
        addr = dwb_adr_o;
        we = dwb_we_o;
        wdata = dwb_dat_o;
        @(posedge clk_i);
        #1;
        dwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        dwb_ack_i = 0;
    endtask
    
    // Task: Execute a single instruction
    task execute_instruction(input [15:0] instr, input [7:0] dmem_data);
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Provide instruction
        iwb_dat_i = instr;
        wait_for_ifetch();
        
        // Check for data memory access
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (!dwe) begin
                // Read operation - provide data
                dwb_dat_i = dmem_data;
            end
        end
    endtask
    
    // Test 1: operand_from_wreg
    task test_operand_from_wreg();
        // MOVWF - Move WREG to file register
        // Opcode: 0000 0001 ffff ffff (MOVWF)
        // This should read WREG as source
        execute_instruction(16'b0000_0001_0000_0001, 8'h00);
        // Check that data bus was driven for file write
        if (dwb_stb_o && dwb_we_o) begin
            // Verify address is file register 0x01
            if (dwb_adr_o !== 12'h001) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 2: operand_from_file
    task test_operand_from_file();
        // MOVF - Move file register to WREG
        // Opcode: 0000 1001 ffff ffff (MOVF)
        execute_instruction(16'b0000_1001_0000_0010, 8'hAA);
        // Check data memory read
        if (dwb_stb_o && !dwb_we_o) begin
            if (dwb_adr_o !== 12'h002) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 3: operand_from_literal
    task test_operand_from_literal();
        // MOVLW - Move literal to WREG
        // Opcode: 0000 1110 kkkk kkkk (MOVLW)
        execute_instruction(16'b0000_1110_0101_0101, 8'h00);
        // No data memory access expected for literal
        if (dwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_literal: unexpected data access");
        end
        test_count++;
    endtask
    
    // Test 4: operand_from_mask
    task test_operand_from_mask();
        // ANDLW - AND literal with WREG
        // Opcode: 0000 1001 kkkk kkkk (ANDLW)
        execute_instruction(16'b0000_1001_1010_1010, 8'h00);
        // No data memory access expected
        if (dwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: unexpected data access");
        end
        test_count++;
    endtask
    
    // Test 5: target_from_file
    task test_target_from_file();
        // ADDWF f,d - Add WREG to file register
        // Opcode: 0001 11df ffff ffff
        execute_instruction(16'b0001_1101_0000_0011, 8'h10);
        // Should write result to file register 0x03
        if (dwb_stb_o && dwb_we_o) begin
            if (dwb_adr_o !== 12'h003) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 6: target_from_literal
    task test_target_from_literal();
        // MOVLB - Move literal to BSR
        // Opcode: 0000 0000 00kk kkkk (MOVLB)
        execute_instruction(16'b0000_0000_0000_0100, 8'h00);
        // Should write to BSR (address 0xFFE0)
        if (dwb_stb_o && dwb_we_o) begin
            if (dwb_adr_o !== 12'hFE0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_literal: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 7: target_from_wreg
    task test_target_from_wreg();
        // MOVWF - Move WREG to file
        // Opcode: 0000 0001 ffff ffff
        execute_instruction(16'b0000_0001_0000_0101, 8'h00);
        // Should write WREG value to file 0x05
        if (dwb_stb_o && dwb_we_o) begin
            if (dwb_adr_o !== 12'h005) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 8: effective_addr_bsr
    task test_effective_addr_bsr();
        // Access banked register using BSR
        // First set BSR to 0x01
        execute_instruction(16'b0000_0000_0000_0001, 8'h00); // MOVLB 1
        // Then access file register with BSR
        // MOVF 0x10,B (banked access)
        execute_instruction(16'b0000_1001_0001_0000, 8'h00);
        // Expected address = BSR<<8 | 0x10 = 0x110
        if (dwb_stb_o && !dwb_we_o) begin
            if (dwb_adr_o !== 12'h110) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 9: effective_addr_bsa
    task test_effective_addr_bsa();
        // Access banked register using BSA (Bank Select Address)
        // MOVF 0x20,BSA (access bank)
        execute_instruction(16'b0000_1001_0010_0000, 8'h00);
        // Expected address = 0x020 (access bank)
        if (dwb_stb_o && !dwb_we_o) begin
            if (dwb_adr_o !== 12'h020) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 10: effective_addr_lit
    task test_effective_addr_lit();
        // Access literal address
        // MOVF 0x30 (literal address)
        execute_instruction(16'b0000_1001_0011_0000, 8'h00);
        // Expected address = 0x030
        if (dwb_stb_o && !dwb_we_o) begin
            if (dwb_adr_o !== 12'h030) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 11: indirect_fsr0
    task test_indirect_fsr0();
        // Set FSR0 to point to 0x100
        execute_instruction(16'b0000_0000_0000_0000, 8'h00); // NOP
        // Access INDF0
        // MOVF INDF0
        execute_instruction(16'b0000_1001_1110_1111, 8'h42); // 0xFFEF = INDF0
        // Should access address pointed by FSR0
        if (dwb_stb_o && !dwb_we_o) begin
            // FSR0 default is 0, so address should be 0x000
            if (dwb_adr_o !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 12: indirect_fsr1
    task test_indirect_fsr1();
        // Access INDF1
        // MOVF INDF1
        execute_instruction(16'b0000_1001_1110_0111, 8'h43); // 0xFFE7 = INDF1
        if (dwb_stb_o && !dwb_we_o) begin
            if (dwb_adr_o !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 13: indirect_fsr2
    task test_indirect_fsr2();
        // Access INDF2
        // MOVF INDF2
        execute_instruction(16'b0000_1001_1101_1111, 8'h44); // 0xFFDF = INDF2
        if (dwb_stb_o && !dwb_we_o) begin
            if (dwb_adr_o !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 14: preinc_fsr0
    task test_preinc_fsr0();
        // Access PREINC0
        // MOVF PREINC0
        execute_instruction(16'b0000_1001_1110_1100, 8'h45); // 0xFFEC = PREINC0
        if (dwb_stb_o && !dwb_we_o) begin
            // FSR0 should be incremented before access
            if (dwb_adr_o !== 12'h001) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 15: postinc_fsr1
    task test_postinc_fsr1();
        // Access POSTINC1
        // MOVF POSTINC1
        execute_instruction(16'b0000_1001_1110_0110, 8'h46); // 0xFFE6 = POSTINC1
        if (dwb_stb_o && !dwb_we_o) begin
            // FSR1 should be accessed then incremented
            if (dwb_adr_o !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Test 16: postdec_fsr2
    task test_postdec_fsr2();
        // Access POSTDEC2
        // MOVF POSTDEC2
        execute_instruction(16'b0000_1001_1101_1101, 8'h47); // 0xFFDD = POSTDEC2
        if (dwb_stb_o && !dwb_we_o) begin
            // FSR2 should be accessed then decremented
            if (dwb_adr_o !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2: incorrect address %h", dwb_adr_o);
            end
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst_i = 0;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Reset DUT
        reset_dut();
        
        // Run all tests
        test_operand_from_wreg();
        test_operand_from_file();
        test_operand_from_literal();
        test_operand_from_mask();
        test_target_from_file();
        test_target_from_literal();
        test_target_from_wreg();
        test_effective_addr_bsr();
        test_effective_addr_bsa();
        test_effective_addr_lit();
        test_indirect_fsr0();
        test_indirect_fsr1();
        test_indirect_fsr2();
        test_preinc_fsr0();
        test_postinc_fsr1();
        test_postdec_fsr2();
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_FETCH]");
        $finish;
    end
    
endmodule
