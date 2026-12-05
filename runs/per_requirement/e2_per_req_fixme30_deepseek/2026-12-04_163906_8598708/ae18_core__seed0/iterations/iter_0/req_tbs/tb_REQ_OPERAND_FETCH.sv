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
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
    endtask
    
    // Task: Wait for instruction fetch
    task wait_for_ifetch();
        // Wait for strobe
        wait(iwb_stb_o == 1);
        // Provide instruction
        @(negedge clk_i);
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
    endtask
    
    // Task: Wait for data memory access
    task wait_for_dmem(output logic [DSIZ-1:0] addr, output logic [7:0] wdata, output logic we);
        wait(dwb_stb_o == 1);
        addr = dwb_adr_o;
        wdata = dwb_dat_o;
        we = dwb_we_o;
        @(negedge clk_i);
        dwb_ack_i = 1;
        @(negedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task: Load instruction and execute
    task execute_instruction(input [15:0] instr);
        // Provide instruction
        iwb_dat_i = instr;
        wait_for_ifetch();
        // Allow execution cycles
        repeat(4) @(negedge clk_i);
    endtask
    
    // Task: Check operand from WREG
    task check_operand_from_wreg();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // MOVWF WREG (0x00FF) - should not access data memory
        execute_instruction(16'h00FF);
        
        // Check no data memory access for WREG source
        if (dwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg - unexpected data memory access");
        end
        test_count++;
    endtask
    
    // Task: Check operand from file register
    task check_operand_from_file();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // MOVF 0x10, W (0x0110) - should access file register 0x10
        execute_instruction(16'h0110);
        
        // Check data memory access
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h010) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - wrong address, expected 0x010 got 0x%h", addr);
        end
        if (we !== 0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - expected read operation");
        end
        test_count++;
    endtask
    
    // Task: Check operand from literal
    task check_operand_from_literal();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // MOVLW 0x42 (0x0C42) - should not access data memory
        execute_instruction(16'h0C42);
        
        if (dwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_literal - unexpected data memory access");
        end
        test_count++;
    endtask
    
    // Task: Check operand from mask
    task check_operand_from_mask();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // BCF 0x20, 3 (0x1420) - should access file register 0x20
        execute_instruction(16'h1420);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h020) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask - wrong address, expected 0x020 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check target from file
    task check_target_from_file();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // MOVWF 0x30 (0x0130) - should write to file register 0x30
        execute_instruction(16'h0130);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h030) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - wrong address, expected 0x030 got 0x%h", addr);
        end
        if (we !== 1) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - expected write operation");
        end
        test_count++;
    endtask
    
    // Task: Check target from literal
    task check_target_from_literal();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // MOVLB 0x05 (0x0105) - should not access data memory
        execute_instruction(16'h0105);
        
        if (dwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_literal - unexpected data memory access");
        end
        test_count++;
    endtask
    
    // Task: Check target from WREG
    task check_target_from_wreg();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // MOVF 0x40, W (0x0140) - should read file, write to WREG
        execute_instruction(16'h0140);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h040) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg - wrong address, expected 0x040 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check effective address with BSR
    task check_effective_addr_bsr();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Set BSR to 0x02 via MOVLB
        execute_instruction(16'h0102);
        
        // Access file register 0x10 with BSR (0x0210)
        execute_instruction(16'h0210);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h210) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr - wrong address, expected 0x210 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check effective address with BSA
    task check_effective_addr_bsa();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Access with bank select address (0x0A10)
        execute_instruction(16'h0A10);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h010) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa - wrong address, expected 0x010 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check effective address with literal
    task check_effective_addr_lit();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Access with literal address (0x0C50)
        execute_instruction(16'h0C50);
        
        if (dwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit - unexpected data memory access");
        end
        test_count++;
    endtask
    
    // Task: Check indirect FSR0
    task check_indirect_fsr0();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Set FSR0 to 0x123
        execute_instruction(16'h0E23); // MOVLW 0x23
        execute_instruction(16'h00E9); // MOVWF FSR0L
        execute_instruction(16'h0E01); // MOVLW 0x01
        execute_instruction(16'h00EA); // MOVWF FSR0H
        
        // Access INDF0 (0xFFEF)
        execute_instruction(16'h01EF);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h123) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0 - wrong address, expected 0x123 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check indirect FSR1
    task check_indirect_fsr1();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Set FSR1 to 0x234
        execute_instruction(16'h0E34); // MOVLW 0x34
        execute_instruction(16'h00E1); // MOVWF FSR1L
        execute_instruction(16'h0E02); // MOVLW 0x02
        execute_instruction(16'h00E2); // MOVWF FSR1H
        
        // Access INDF1 (0xFFE7)
        execute_instruction(16'h01E7);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h234) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1 - wrong address, expected 0x234 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check indirect FSR2
    task check_indirect_fsr2();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Set FSR2 to 0x345
        execute_instruction(16'h0E45); // MOVLW 0x45
        execute_instruction(16'h00D9); // MOVWF FSR2L
        execute_instruction(16'h0E03); // MOVLW 0x03
        execute_instruction(16'h00DA); // MOVWF FSR2H
        
        // Access INDF2 (0xFFDF)
        execute_instruction(16'h01DF);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h345) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2 - wrong address, expected 0x345 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check pre-increment FSR0
    task check_preinc_fsr0();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Set FSR0 to 0x100
        execute_instruction(16'h0E00); // MOVLW 0x00
        execute_instruction(16'h00E9); // MOVWF FSR0L
        execute_instruction(16'h0E01); // MOVLW 0x01
        execute_instruction(16'h00EA); // MOVWF FSR0H
        
        // Access PREINC0 (0xFFEC)
        execute_instruction(16'h01EC);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h101) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0 - wrong address, expected 0x101 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check post-increment FSR1
    task check_postinc_fsr1();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Set FSR1 to 0x200
        execute_instruction(16'h0E00); // MOVLW 0x00
        execute_instruction(16'h00E1); // MOVWF FSR1L
        execute_instruction(16'h0E02); // MOVLW 0x02
        execute_instruction(16'h00E2); // MOVWF FSR1H
        
        // Access POSTINC1 (0xFFE6)
        execute_instruction(16'h01E6);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h200) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1 - wrong address, expected 0x200 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check post-decrement FSR2
    task check_postdec_fsr2();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Set FSR2 to 0x300
        execute_instruction(16'h0E00); // MOVLW 0x00
        execute_instruction(16'h00D9); // MOVWF FSR2L
        execute_instruction(16'h0E03); // MOVLW 0x03
        execute_instruction(16'h00DA); // MOVWF FSR2H
        
        // Access POSTDEC2 (0xFFDD)
        execute_instruction(16'h01DD);
        
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h300) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2 - wrong address, expected 0x300 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        reset_dut();
        
        // Run all checks
        check_operand_from_wreg();
        check_operand_from_file();
        check_operand_from_literal();
        check_operand_from_mask();
        check_target_from_file();
        check_target_from_literal();
        check_target_from_wreg();
        check_effective_addr_bsr();
        check_effective_addr_bsa();
        check_effective_addr_lit();
        check_indirect_fsr0();
        check_indirect_fsr1();
        check_indirect_fsr2();
        check_preinc_fsr0();
        check_postinc_fsr1();
        check_postdec_fsr2();
        
        $display("PASS: [REQ_OPERAND_FETCH]");
        $finish;
    end
    
endmodule
