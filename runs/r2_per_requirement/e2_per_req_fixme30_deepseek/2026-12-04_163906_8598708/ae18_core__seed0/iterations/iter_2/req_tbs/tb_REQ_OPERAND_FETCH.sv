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
    integer timeout_count = 0;
    parameter TIMEOUT_LIMIT = 10000;
    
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
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Global timeout - simulation hung");
    end
    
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
        // Wait for reset to complete - allow more time for initialization
        repeat(20) @(negedge clk_i);
    endtask
    
    // Task: Wait for instruction fetch with timeout
    task wait_for_ifetch();
        timeout_count = 0;
        while (iwb_stb_o !== 1) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > TIMEOUT_LIMIT) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout waiting for instruction fetch strobe");
            end
        end
        // Verify it's a read operation
        if (iwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Instruction fetch should be a read");
        end
        // Provide instruction
        @(negedge clk_i);
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
    endtask
    
    // Task: Wait for data memory access with timeout
    task wait_for_dmem(output logic [DSIZ-1:0] addr, output logic [7:0] wdata, output logic we);
        timeout_count = 0;
        while (dwb_stb_o !== 1) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > TIMEOUT_LIMIT) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout waiting for data memory strobe");
            end
        end
        addr = dwb_adr_o;
        wdata = dwb_dat_o;
        we = dwb_we_o;
        @(negedge clk_i);
        dwb_ack_i = 1;
        @(negedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task: Check no data memory access
    task check_no_dmem();
        timeout_count = 0;
        // Wait a few cycles to see if dmem strobe appears
        repeat(10) begin
            @(negedge clk_i);
            if (dwb_stb_o === 1) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Unexpected data memory access");
            end
        end
    endtask
    
    // Task: Execute instruction and wait for completion
    task execute_instruction(input [15:0] instr);
        // Provide instruction
        iwb_dat_i = instr;
        wait_for_ifetch();
        // Allow execution cycles
        repeat(8) @(negedge clk_i);
    endtask
    
    // Task: Set FSR register
    task set_fsr(input [1:0] fsr_sel, input [11:0] value);
        logic [7:0] low_byte, high_byte;
        logic [15:0] movlw_instr;
        logic [15:0] movwf_instr;
        
        low_byte = value[7:0];
        high_byte = value[11:8];
        
        // MOVLW low_byte (opcode 0x0Cxx)
        movlw_instr = {4'hC, low_byte};
        execute_instruction(movlw_instr);
        
        // MOVWF FSRxL (opcode 0x00xx with address)
        case (fsr_sel)
            2'b00: movwf_instr = {8'h00, 8'hE9}; // FSR0L
            2'b01: movwf_instr = {8'h00, 8'hE1}; // FSR1L
            2'b10: movwf_instr = {8'h00, 8'hD9}; // FSR2L
            default: movwf_instr = 16'h0000;
        endcase
        execute_instruction(movwf_instr);
        
        // MOVLW high_byte
        movlw_instr = {4'hC, high_byte};
        execute_instruction(movlw_instr);
        
        // MOVWF FSRxH
        case (fsr_sel)
            2'b00: movwf_instr = {8'h00, 8'hEA}; // FSR0H
            2'b01: movwf_instr = {8'h00, 8'hE2}; // FSR1H
            2'b10: movwf_instr = {8'h00, 8'hDA}; // FSR2H
            default: movwf_instr = 16'h0000;
        endcase
        execute_instruction(movwf_instr);
    endtask
    
    // Task: Check operand from WREG
    task check_operand_from_wreg();
        // MOVWF WREG - should not access data memory
        execute_instruction(16'h00E8); // MOVWF WREG
        check_no_dmem();
        test_count++;
    endtask
    
    // Task: Check operand from file register
    task check_operand_from_file();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // MOVF 0x10, W - should access file register 0x10
        execute_instruction(16'h0110);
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
        // MOVLW 0x42 - should not access data memory
        execute_instruction(16'h0C42);
        check_no_dmem();
        test_count++;
    endtask
    
    // Task: Check operand from mask
    task check_operand_from_mask();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // BCF 0x20, 3 - should access file register 0x20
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
        
        // MOVWF 0x30 - should write to file register 0x30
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
        // MOVLB 0x05 - should not access data memory
        execute_instruction(16'h0105);
        check_no_dmem();
        test_count++;
    endtask
    
    // Task: Check target from WREG
    task check_target_from_wreg();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // MOVF 0x40, W - should read file, write to WREG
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
        
        // Access file register 0x10 with BSR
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
        
        // Access with bank select address
        execute_instruction(16'h0A10);
        wait_for_dmem(addr, wdata, we);
        if (addr !== 12'h010) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa - wrong address, expected 0x010 got 0x%h", addr);
        end
        test_count++;
    endtask
    
    // Task: Check effective address with literal
    task check_effective_addr_lit();
        // MOVLW with literal - should not access data memory
        execute_instruction(16'h0C50);
        check_no_dmem();
        test_count++;
    endtask
    
    // Task: Check indirect FSR0
    task check_indirect_fsr0();
        logic [DSIZ-1:0] addr;
        logic [7:0] wdata;
        logic we;
        
        // Set FSR0 to 0x123
        set_fsr(2'b00, 12'h123);
        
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
        set_fsr(2'b01, 12'h234);
        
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
        set_fsr(2'b10, 12'h345);
        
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
        set_fsr(2'b00, 12'h100);
        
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
        set_fsr(2'b01, 12'h200);
        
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
        set_fsr(2'b10, 12'h300);
        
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
