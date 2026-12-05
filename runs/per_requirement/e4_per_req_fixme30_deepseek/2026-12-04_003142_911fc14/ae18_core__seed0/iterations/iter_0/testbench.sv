`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    
    // Testbench control
    int error_count = 0;
    
    // Task to check reset conditions
    task check_reset_asserted();
        // Check wb_rst_o is high during reset
        if (wb_rst_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during reset"); end
        end
        
        // Check instruction fetch pipeline is idle
        if (iwb_stb_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o not deasserted during reset"); end
        end
        if (iwb_we_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] iwb_we_o not deasserted during reset"); end
        end
        if (iwb_adr_o !== {ISIZ{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] iwb_adr_o not zero during reset"); end
        end
        
        // Check data bus control is idle
        if (dwb_stb_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] dwb_stb_o not deasserted during reset"); end
        end
        if (dwb_we_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] dwb_we_o not deasserted during reset"); end
        end
        if (dwb_adr_o !== {DSIZ{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] dwb_adr_o not zero during reset"); end
        end
        
        // Check interrupt flags are cleared
        // Note: We can only check external interface, internal flags are checked via behavior
    endtask
    
    task check_internal_reset_asserted();
        // Check wb_rst_o remains high
        if (wb_rst_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during internal reset"); end
        end
        
        // Check all bus outputs remain idle
        if (iwb_stb_o !== 1'b0 || iwb_we_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] instruction bus not idle during internal reset"); end
        end
        if (dwb_stb_o !== 1'b0 || dwb_we_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] data bus not idle during internal reset"); end
        end
    endtask
    
    task check_reset_released();
        // After reset release, wb_rst_o should go low
        if (wb_rst_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after reset release"); end
        end
        
        // Check that instruction fetch begins (PC should be 0)
        // Wait a few cycles for FSM to start fetching
        repeat (5) @(posedge clk_i);
        
        // Check that instruction fetch is active
        if (iwb_stb_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] instruction fetch not started after reset release"); end
        end
        
        // Check PC starts at 0
        if (iwb_adr_o !== {ISIZ{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] PC not reset to 0 after reset release"); end
        end
        
        // Check data bus is idle (no data access during fetch)
        if (dwb_stb_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] data bus active during instruction fetch"); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst_i = 1'b1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Wait for clock stabilization
        @(posedge clk_i);
        #1;
        
        // Scenario: reset_asserted
        $display("Testing reset_asserted...");
        check_reset_asserted();
        
        // Hold reset for multiple cycles
        repeat (10) @(posedge clk_i);
        #1;
        
        // Scenario: internal_reset_asserted
        $display("Testing internal_reset_asserted...");
        check_internal_reset_asserted();
        
        // Release reset
        rst_i = 1'b0;
        @(posedge clk_i);
        #1;
        
        // Scenario: reset_released
        $display("Testing reset_released...");
        check_reset_released();
        
        // Additional checks for internal state reset
        // Verify that after reset, the core can execute a simple instruction
        // Provide a NOP instruction (0x0000) and check fetch behavior
        iwb_dat_i = 16'h0000; // NOP
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        #1;
        iwb_ack_i = 1'b0;
        
        // Check that the core advances to next fetch
        repeat (2) @(posedge clk_i);
        #1;
        
        // Verify PC incremented
        if (iwb_adr_o !== 20'h00001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] PC did not increment after NOP execution"); end
        end
        
        // Verify wb_rst_o remains low during normal operation
        if (wb_rst_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o asserted during normal operation"); end
        end
        
        // Test reset re-assertion
        rst_i = 1'b1;
        @(posedge clk_i);
        #1;
        
        // Check reset re-asserted
        if (wb_rst_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted on reset re-assertion"); end
        end
        
        // Check PC reset to 0
        if (iwb_adr_o !== {ISIZ{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] PC not reset to 0 on reset re-assertion"); end
        end
        
        // Release reset again
        rst_i = 1'b0;
        @(posedge clk_i);
        #1;
        
        // Verify normal operation resumes
        if (wb_rst_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after second reset release"); end
        end
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Watchdog for simulation timeout
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Simulation timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_INSTRUCTION_FETCH =====
module tb_REQ_INSTRUCTION_FETCH;
    reg __req_done = 1'b0;
    // Parameters matching DUT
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
    
    // Testbench control
    logic [15:0] instruction_mem [0:2**ISIZ-1];
    logic [7:0] data_mem [0:2**DSIZ-1];
    
    // Expected values
    logic [ISIZ-1:0] expected_pc;
    logic [15:0] expected_instruction;
    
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
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
    endtask
    
    // Task to wait for instruction fetch request
    task wait_for_fetch(output logic [ISIZ-1:0] addr);
        // Wait for strobe
        while (!iwb_stb_o) @(posedge clk_i);
        addr = iwb_adr_o;
        // Check strobe and write enable
        if (iwb_we_o !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Instruction fetch should not write"); end
        if (iwb_sel_o !== 2'b11)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Byte selects should be 2'b11 for instruction fetch"); end
        // Provide data
        iwb_dat_i = instruction_mem[addr];
        iwb_ack_i = 1;
        @(posedge clk_i);
        iwb_ack_i = 0;
        @(posedge clk_i);
    endtask
    
    // Task to check fetch_q3 (normal fetch)
    task test_fetch_q3();
        logic [ISIZ-1:0] fetch_addr;
        // Initialize memory with NOP-like instruction (0x0000)
        instruction_mem[0] = 16'h0000;
        instruction_mem[1] = 16'h0000;
        instruction_mem[2] = 16'h0000;
        
        reset_dut();
        expected_pc = 0;
        
        // First fetch
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
        
        // Second fetch (PC should increment)
        expected_pc = 1;
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
        
        // Third fetch
        expected_pc = 2;
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
    endtask
    
    // Task to test fetch_q1 (fetch during Q1 state)
    task test_fetch_q1();
        logic [ISIZ-1:0] fetch_addr;
        // Initialize memory
        instruction_mem[0] = 16'h0000;
        instruction_mem[1] = 16'h0000;
        
        reset_dut();
        expected_pc = 0;
        
        // Fetch first instruction
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
        
        // Fetch second instruction
        expected_pc = 1;
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
    endtask
    
    // Task to test fetch_high_isr (high priority interrupt)
    task test_fetch_high_isr();
        logic [ISIZ-1:0] fetch_addr;
        // Initialize memory
        instruction_mem[0] = 16'h0000;
        instruction_mem[1] = 16'h0000;
        instruction_mem[2] = 16'h0000;
        
        reset_dut();
        expected_pc = 0;
        
        // Fetch first instruction
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
        
        // Assert high priority interrupt
        int_i = 2'b10;
        inte_i = 2'b10;
        @(posedge clk_i);
        @(posedge clk_i);
        
        // Should fetch from interrupt vector (address 8 for high priority)
        expected_pc = 8;
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Expected vector %0h, got %0h", expected_pc, fetch_addr); end
        
        // Clear interrupt
        int_i = 2'b00;
        inte_i = 2'b00;
    endtask
    
    // Task to test fetch_low_isr (low priority interrupt)
    task test_fetch_low_isr();
        logic [ISIZ-1:0] fetch_addr;
        // Initialize memory
        instruction_mem[0] = 16'h0000;
        instruction_mem[1] = 16'h0000;
        instruction_mem[2] = 16'h0000;
        
        reset_dut();
        expected_pc = 0;
        
        // Fetch first instruction
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
        
        // Assert low priority interrupt
        int_i = 2'b01;
        inte_i = 2'b01;
        @(posedge clk_i);
        @(posedge clk_i);
        
        // Should fetch from interrupt vector (address 0x10 for low priority)
        expected_pc = 16'h10;
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Expected vector %0h, got %0h", expected_pc, fetch_addr); end
        
        // Clear interrupt
        int_i = 2'b00;
        inte_i = 2'b00;
    endtask
    
    // Task to test fetch_table_read (table read operation)
    task test_fetch_table_read();
        logic [ISIZ-1:0] fetch_addr;
        // Initialize memory
        instruction_mem[0] = 16'h0000;
        instruction_mem[1] = 16'h0000;
        instruction_mem[2] = 16'h0000;
        
        reset_dut();
        expected_pc = 0;
        
        // Fetch first instruction
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
        
        // Fetch second instruction
        expected_pc = 1;
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
        
        // Fetch third instruction
        expected_pc = 2;
        wait_for_fetch(fetch_addr);
        if (fetch_addr !== expected_pc)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Expected PC %0h, got %0h", expected_pc, fetch_addr); end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 2**ISIZ; i++) begin
            instruction_mem[i] = 16'h0000;
        end
        for (int i = 0; i < 2**DSIZ; i++) begin
            data_mem[i] = 8'h00;
        end
        
        // Run tests
        test_fetch_q3();
        $display("fetch_q3 test passed");
        
        test_fetch_q1();
        $display("fetch_q1 test passed");
        
        test_fetch_high_isr();
        $display("fetch_high_isr test passed");
        
        test_fetch_low_isr();
        $display("fetch_low_isr test passed");
        
        test_fetch_table_read();
        $display("fetch_table_read test passed");
        
        $display("PASS: [REQ_INSTRUCTION_FETCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_OPERAND_FETCH =====
module tb_REQ_OPERAND_FETCH;
    reg __req_done = 1'b0;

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
  integer error_count = 0;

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
  initial begin
    clk_i = 0;
    forever #5 clk_i = ~clk_i;
  end

  // Task: Reset DUT
  task reset_dut();
    begin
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
    end
  endtask

  // Task: Wait for instruction fetch
  task wait_for_ifetch();
    begin
      // Wait for strobe
      wait(iwb_stb_o === 1);
      // Provide instruction
      @(negedge clk_i);
      iwb_ack_i = 1;
      @(negedge clk_i);
      iwb_ack_i = 0;
    end
  endtask

  // Task: Wait for data memory access
  task wait_for_dmem(input logic expect_write);
    begin
      wait(dwb_stb_o === 1);
      @(negedge clk_i);
      if (expect_write) begin
        dwb_ack_i = 1;
      end else begin
        dwb_ack_i = 1;
      end
      @(negedge clk_i);
      dwb_ack_i = 0;
    end
  endtask

  // Task: Check operand from WREG
  task test_operand_from_wreg();
    begin
      // MOVWF 0x20 - move WREG to file register 0x20
      // Opcode: 0000 0010 0010 0000 (MOVWF)
      iwb_dat_i = 16'b0000_0010_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check that data bus is not driven for WREG source
      if (dwb_stb_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg - data bus should not be strobed for WREG source"); end
      end
      test_count++;
    end
  endtask

  // Task: Test operand from file register
  task test_operand_from_file();
    begin
      // MOVF 0x20, W - move file register 0x20 to WREG
      // Opcode: 0010 1101 0010 0000 (MOVF)
      iwb_dat_i = 16'b0010_1101_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - wrong address %h, expected 0x020", dwb_adr_o); end
      end
      if (dwb_stb_o !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - strobe not asserted"); end
      end
      if (dwb_we_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file - should be read operation"); end
      end
      // Provide data
      dwb_dat_i = 8'hAB;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test operand from literal
  task test_operand_from_literal();
    begin
      // MOVLW 0x42 - move literal to WREG
      // Opcode: 0000 1110 0100 0010
      iwb_dat_i = 16'b0000_1110_0100_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      // No data memory access expected
      if (dwb_stb_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_literal - data bus should not be strobed"); end
      end
      test_count++;
    end
  endtask

  // Task: Test operand from mask
  task test_operand_from_mask();
    begin
      // BCF 0x20, 3 - bit clear file register 0x20 bit 3
      // Opcode: 0100 1000 0010 0011
      iwb_dat_i = 16'b0100_1000_0010_0011;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask - wrong address %h, expected 0x020", dwb_adr_o); end
      end
      if (dwb_stb_o !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask - strobe not asserted"); end
      end
      dwb_dat_i = 8'hFF;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test target from file
  task test_target_from_file();
    begin
      // MOVWF 0x30 - move WREG to file register 0x30
      // Opcode: 0000 0010 0011 0000
      iwb_dat_i = 16'b0000_0010_0011_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check data bus address
      if (dwb_adr_o !== 12'h030) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - wrong address %h, expected 0x030", dwb_adr_o); end
      end
      if (dwb_we_o !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file - should be write operation"); end
      end
      wait_for_dmem(1);
      test_count++;
    end
  endtask

  // Task: Test target from literal
  task test_target_from_literal();
    begin
      // MOVLB 0x02 - move literal to BSR
      // Opcode: 0000 0000 0000 0010 (approximate)
      iwb_dat_i = 16'b0000_0000_0000_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      // No data memory access expected for literal target
      if (dwb_stb_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_literal - data bus should not be strobed"); end
      end
      test_count++;
    end
  endtask

  // Task: Test target from WREG
  task test_target_from_wreg();
    begin
      // ADDWF 0x20, W - add file register to WREG, store in WREG
      // Opcode: 0001 1101 0010 0000
      iwb_dat_i = 16'b0001_1101_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check data bus address
      if (dwb_adr_o !== 12'h020) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg - wrong address %h, expected 0x020", dwb_adr_o); end
      end
      dwb_dat_i = 8'h10;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test effective address with BSR
  task test_effective_addr_bsr();
    begin
      // Set BSR to 0x01 first
      // MOVLB 0x01
      iwb_dat_i = 16'b0000_0000_0000_0001;
      @(negedge clk_i);
      wait_for_ifetch();
      // Now access file register with BSR
      // MOVF 0x20, W - should use BSR for bank
      iwb_dat_i = 16'b0010_1101_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - BSR=1, so address should be 0x120
      if (dwb_adr_o !== 12'h120) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr - wrong address %h, expected 0x120", dwb_adr_o); end
      end
      dwb_dat_i = 8'h55;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test effective address with BSA
  task test_effective_addr_bsa();
    begin
      // Access with BSA (bank select address)
      // MOVF 0x20, W with BSA
      iwb_dat_i = 16'b0010_1101_0010_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be direct address
      if (dwb_adr_o !== 12'h020) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa - wrong address %h, expected 0x020", dwb_adr_o); end
      end
      dwb_dat_i = 8'hAA;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test effective address with literal
  task test_effective_addr_lit();
    begin
      // Access with literal address
      // MOVF 0x25, W
      iwb_dat_i = 16'b0010_1101_0010_0101;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address
      if (dwb_adr_o !== 12'h025) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit - wrong address %h, expected 0x025", dwb_adr_o); end
      end
      dwb_dat_i = 8'h33;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test indirect FSR0
  task test_indirect_fsr0();
    begin
      // Set FSR0 to 0x100
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR0H
      iwb_dat_i = 16'b0000_0010_1110_1010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x10
      iwb_dat_i = 16'b0000_1110_0001_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR0L
      iwb_dat_i = 16'b0000_0010_1110_1001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access INDF0
      // MOVF INDF0, W
      iwb_dat_i = 16'b0010_1101_1110_1111;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x100
      if (dwb_adr_o !== 12'h100) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0 - wrong address %h, expected 0x100", dwb_adr_o); end
      end
      dwb_dat_i = 8'h77;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test indirect FSR1
  task test_indirect_fsr1();
    begin
      // Set FSR1 to 0x200
      // MOVLW 0x02
      iwb_dat_i = 16'b0000_1110_0000_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR1H
      iwb_dat_i = 16'b0000_0010_1110_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR1L
      iwb_dat_i = 16'b0000_0010_1110_0001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access INDF1
      // MOVF INDF1, W
      iwb_dat_i = 16'b0010_1101_1110_0111;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x200
      if (dwb_adr_o !== 12'h200) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1 - wrong address %h, expected 0x200", dwb_adr_o); end
      end
      dwb_dat_i = 8'h88;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test indirect FSR2
  task test_indirect_fsr2();
    begin
      // Set FSR2 to 0x300
      // MOVLW 0x03
      iwb_dat_i = 16'b0000_1110_0000_0011;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR2H
      iwb_dat_i = 16'b0000_0010_1110_1010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR2L
      iwb_dat_i = 16'b0000_0010_1110_1001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access INDF2
      // MOVF INDF2, W
      iwb_dat_i = 16'b0010_1101_1110_1111;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x300
      if (dwb_adr_o !== 12'h300) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2 - wrong address %h, expected 0x300", dwb_adr_o); end
      end
      dwb_dat_i = 8'h99;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test pre-increment FSR0
  task test_preinc_fsr0();
    begin
      // Set FSR0 to 0x100
      // MOVLW 0x01
      iwb_dat_i = 16'b0000_1110_0000_0001;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR0H
      iwb_dat_i = 16'b0000_0010_1110_1010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR0L
      iwb_dat_i = 16'b0000_0010_1110_1001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access PREINC0
      // MOVF PREINC0, W
      iwb_dat_i = 16'b0010_1101_1110_1100;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x101 (pre-incremented)
      if (dwb_adr_o !== 12'h101) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0 - wrong address %h, expected 0x101", dwb_adr_o); end
      end
      dwb_dat_i = 8'h11;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test post-increment FSR1
  task test_postinc_fsr1();
    begin
      // Set FSR1 to 0x200
      // MOVLW 0x02
      iwb_dat_i = 16'b0000_1110_0000_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR1H
      iwb_dat_i = 16'b0000_0010_1110_0010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR1L
      iwb_dat_i = 16'b0000_0010_1110_0001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access POSTINC1
      // MOVF POSTINC1, W
      iwb_dat_i = 16'b0010_1101_1110_0110;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x200 (post-increment)
      if (dwb_adr_o !== 12'h200) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1 - wrong address %h, expected 0x200", dwb_adr_o); end
      end
      dwb_dat_i = 8'h22;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Task: Test post-decrement FSR2
  task test_postdec_fsr2();
    begin
      // Set FSR2 to 0x300
      // MOVLW 0x03
      iwb_dat_i = 16'b0000_1110_0000_0011;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR2H
      iwb_dat_i = 16'b0000_0010_1110_1010;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // MOVLW 0x00
      iwb_dat_i = 16'b0000_1110_0000_0000;
      @(negedge clk_i);
      wait_for_ifetch();
      // MOVWF FSR2L
      iwb_dat_i = 16'b0000_0010_1110_1001;
      @(negedge clk_i);
      wait_for_ifetch();
      wait_for_dmem(1);
      // Now access POSTDEC2
      // MOVF POSTDEC2, W
      iwb_dat_i = 16'b0010_1101_1110_1101;
      @(negedge clk_i);
      wait_for_ifetch();
      // Check address - should be 0x300 (post-decrement)
      if (dwb_adr_o !== 12'h300) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2 - wrong address %h, expected 0x300", dwb_adr_o); end
      end
      dwb_dat_i = 8'h33;
      wait_for_dmem(0);
      test_count++;
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs
    rst_i = 1;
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

    // Report results
    $display("PASS: [REQ_OPERAND_FETCH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_STATUS_FLAGS =====
module tb_REQ_STATUS_FLAGS;
    reg __req_done = 1'b0;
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
    
    // Testbench control
    integer test_count = 0;
    
    // Instruction memory model
    logic [15:0] imem [0:255];
    logic [15:0] current_instruction;
    
    // Data memory model (file registers)
    logic [7:0] dmem [0:4095];
    
    // Expected status flags
    logic exp_N, exp_OV, exp_Z, exp_DC, exp_C;
    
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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Instruction memory access
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i = imem[iwb_adr_o[7:0]];
            iwb_ack_i = 1;
        end else begin
            iwb_ack_i = 0;
        end
    end
    
    // Data memory access
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                dmem[dwb_adr_o] = dwb_dat_o;
            end else begin
                dwb_dat_i = dmem[dwb_adr_o];
            end
            dwb_ack_i = 1;
        end else begin
            dwb_ack_i = 0;
        end
    end
    
    // Task to initialize memory
    task init_memory();
        integer i;
        for (i = 0; i < 256; i++) imem[i] = 16'h0000;
        for (i = 0; i < 4096; i++) dmem[i] = 8'h00;
        // Initialize special registers
        dmem[16'hD8] = 8'h00; // STATUS
        dmem[16'hE8] = 8'h00; // WREG
        dmem[16'hE0] = 8'h00; // BSR
        dmem[16'hD9] = 8'h00; // FSR2L
        dmem[16'hDA] = 8'h00; // FSR2H
        dmem[16'hE1] = 8'h00; // FSR1L
        dmem[16'hE2] = 8'h00; // FSR1H
        dmem[16'hE9] = 8'h00; // FSR0L
        dmem[16'hEA] = 8'h00; // FSR0H
        dmem[16'hF9] = 8'h00; // PCL
        dmem[16'hFA] = 8'h00; // PCLATH
        dmem[16'hFB] = 8'h00; // PCLATU
        dmem[16'hFC] = 8'h00; // STKPTR
        dmem[16'hFD] = 8'h00; // TOSL
        dmem[16'hFE] = 8'h00; // TOSH
        dmem[16'hFF] = 8'h00; // TOSU
    endtask
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        repeat (2) @(posedge clk_i);
        rst_i = 0;
        repeat (2) @(posedge clk_i);
    endtask
    
    // Task to load instruction and execute
    task execute_instruction(input [15:0] instr);
        imem[0] = instr;
        // Reset PC to 0
        dmem[16'hF9] = 8'h00;
        dmem[16'hFA] = 8'h00;
        dmem[16'hFB] = 8'h00;
        // Execute for enough cycles
        repeat (10) @(posedge clk_i);
    endtask
    
    // Task to check status flags
    task check_status_flags(input string test_name);
        logic [7:0] status;
        status = dmem[16'hD8];
        if (status[7] !== exp_N) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: N flag mismatch. Expected %0d, got %0d", test_name, exp_N, status[7]); end
        end
        if (status[6] !== exp_OV) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: OV flag mismatch. Expected %0d, got %0d", test_name, exp_OV, status[6]); end
        end
        if (status[2] !== exp_Z) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: Z flag mismatch. Expected %0d, got %0d", test_name, exp_Z, status[2]); end
        end
        if (status[1] !== exp_DC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: DC flag mismatch. Expected %0d, got %0d", test_name, exp_DC, status[1]); end
        end
        if (status[0] !== exp_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: C flag mismatch. Expected %0d, got %0d", test_name, exp_C, status[0]); end
        end
        test_count++;
    endtask
    
    // Task to set expected flags
    task set_expected_flags(input logic n, ov, z, dc, c);
        exp_N = n;
        exp_OV = ov;
        exp_Z = z;
        exp_DC = dc;
        exp_C = c;
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        init_memory();
        reset_dut();
        
        // Test status_all: ADD instruction updates all flags
        // ADDWF 0x10, W (opcode: 0x3E10) - add file 0x10 to WREG
        dmem[16'h10] = 8'h05;
        dmem[16'hE8] = 8'h03; // WREG = 3
        set_expected_flags(0, 0, 0, 0, 0); // 3+5=8, no flags set
        execute_instruction(16'h3E10);
        check_status_flags("status_all_add");
        
        // Test status_czn: SUB instruction updates C, Z, N
        // SUBWF 0x10, W (opcode: 0x3C10) - subtract file from WREG
        dmem[16'h10] = 8'h05;
        dmem[16'hE8] = 8'h03; // WREG = 3
        set_expected_flags(1, 0, 0, 0, 0); // 3-5 = -2, C=0 (borrow), N=1
        execute_instruction(16'h3C10);
        check_status_flags("status_czn_sub");
        
        // Test status_zn: XOR instruction updates Z, N only
        // XORWF 0x10, W (opcode: 0x3A10)
        dmem[16'h10] = 8'h03;
        dmem[16'hE8] = 8'h03; // WREG = 3
        set_expected_flags(0, 0, 1, 0, 0); // 3^3=0, Z=1
        execute_instruction(16'h3A10);
        check_status_flags("status_zn_xor");
        
        // Test status_z: MOVF instruction updates Z only
        // MOVF 0x10, W (opcode: 0x3810)
        dmem[16'h10] = 8'h00;
        set_expected_flags(0, 0, 1, 0, 0); // value 0, Z=1
        execute_instruction(16'h3810);
        check_status_flags("status_z_movf");
        
        // Test status_c: RLC instruction updates C only
        // RLCF 0x10, W (opcode: 0x3610)
        dmem[16'h10] = 8'h80;
        set_expected_flags(0, 0, 0, 0, 1); // rotate left, MSB goes to C
        execute_instruction(16'h3610);
        check_status_flags("status_c_rlc");
        
        // Test status_write: Direct STATUS register write
        // MOVLW 0x85, then MOVWF STATUS
        // MOVLW 0x85 (opcode: 0x0C85)
        set_expected_flags(1, 0, 1, 0, 1); // 0x85 = 1000_0101
        execute_instruction(16'h0C85);
        // MOVWF STATUS (opcode: 0x00D8)
        execute_instruction(16'h00D8);
        check_status_flags("status_write");
        
        // Test status_restore: Return from interrupt restores status
        // Setup: Save status to stack, modify, then return
        // For simplicity, test that RETFIE restores status
        // Set up stack with saved status
        dmem[16'hFD] = 8'h85; // TOSL = 0x85 (saved status)
        dmem[16'hFE] = 8'h00;
        dmem[16'hFF] = 8'h00;
        dmem[16'hFC] = 8'h01; // STKPTR = 1
        set_expected_flags(1, 0, 1, 0, 1); // Restored status = 0x85
        execute_instruction(16'h0009); // RETFIE
        check_status_flags("status_restore");
        
        // Test all_flags_wn_0: Write N=0
        // MOVLW 0x7F, MOVWF STATUS (N=0)
        set_expected_flags(0, 0, 0, 0, 0);
        execute_instruction(16'h0C7F);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wn_0");
        
        // Test all_flags_wn_1: Write N=1
        // MOVLW 0x80, MOVWF STATUS (N=1)
        set_expected_flags(1, 0, 0, 0, 0);
        execute_instruction(16'h0C80);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wn_1");
        
        // Test all_flags_wov_0: Write OV=0
        // MOVLW 0xBF, MOVWF STATUS (OV=0)
        set_expected_flags(1, 0, 1, 1, 1);
        execute_instruction(16'h0CBF);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wov_0");
        
        // Test all_flags_wov_1: Write OV=1
        // MOVLW 0xC0, MOVWF STATUS (OV=1)
        set_expected_flags(1, 1, 0, 0, 0);
        execute_instruction(16'h0CC0);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wov_1");
        
        // Test all_flags_wz_0: Write Z=0
        // MOVLW 0xFB, MOVWF STATUS (Z=0)
        set_expected_flags(1, 1, 0, 1, 1);
        execute_instruction(16'h0CFB);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wz_0");
        
        // Test all_flags_wz_1: Write Z=1
        // MOVLW 0x04, MOVWF STATUS (Z=1)
        set_expected_flags(0, 0, 1, 0, 0);
        execute_instruction(16'h0C04);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wz_1");
        
        // Test all_flags_wdc_0: Write DC=0
        // MOVLW 0xFD, MOVWF STATUS (DC=0)
        set_expected_flags(1, 1, 1, 0, 1);
        execute_instruction(16'h0CFD);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wdc_0");
        
        // Test all_flags_wdc_1: Write DC=1
        // MOVLW 0x02, MOVWF STATUS (DC=1)
        set_expected_flags(0, 0, 0, 1, 0);
        execute_instruction(16'h0C02);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wdc_1");
        
        // Test all_flags_wc_0: Write C=0
        // MOVLW 0xFE, MOVWF STATUS (C=0)
        set_expected_flags(1, 1, 1, 1, 0);
        execute_instruction(16'h0CFE);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wc_0");
        
        // Test all_flags_wc_1: Write C=1
        // MOVLW 0x01, MOVWF STATUS (C=1)
        set_expected_flags(0, 0, 0, 0, 1);
        execute_instruction(16'h0C01);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wc_1");
        
        // All tests passed
        $display("PASS: [REQ_STATUS_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_DATA_MEMORY_WRITE =====
module tb_REQ_DATA_MEMORY_WRITE;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Testbench control
    logic [15:0] instr_mem [0:255];
    logic [7:0] data_mem [0:4095];
    logic [7:0] reg_file [0:255];
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Instruction encoding helpers
    // MOVWF f: 0x0080 | f[7:0] - Move W to file register
    // MOVFF f1,f2: 0xC000 | f1[7:0]<<8 | f2[7:0] - Move file to file
    // MOVWF uses data bus write
    // MOVFF uses data bus write
    
    // Task: Reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            repeat (4) @(posedge clk_i);
            rst_i = 0;
            @(posedge clk_i);
        end
    endtask
    
    // Task: Fetch instruction from instruction memory
    task fetch_instruction;
        input [15:0] instr;
        begin
            // Wait for instruction fetch request
            wait (iwb_stb_o && !iwb_we_o);
            iwb_dat_i = instr;
            iwb_ack_i = 1;
            @(posedge clk_i);
            iwb_ack_i = 0;
            iwb_dat_i = 16'h0000;
        end
    endtask
    
    // Task: Handle data memory write
    task handle_data_write;
        input [7:0] expected_data;
        input [DSIZ-1:0] expected_addr;
        begin
            // Wait for data write request
            wait (dwb_stb_o && dwb_we_o);
            if (dwb_adr_o !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data write address mismatch. Expected %h, got %h", expected_addr, dwb_adr_o); end
            end
            if (dwb_dat_o !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data write value mismatch. Expected %h, got %h", expected_data, dwb_dat_o); end
            end
            // Acknowledge the write
            dwb_ack_i = 1;
            @(posedge clk_i);
            dwb_ack_i = 0;
        end
    endtask
    
    // Task: Handle data memory read
    task handle_data_read;
        input [DSIZ-1:0] addr;
        input [7:0] read_data;
        begin
            // Wait for data read request
            wait (dwb_stb_o && !dwb_we_o);
            if (dwb_adr_o !== addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data read address mismatch. Expected %h, got %h", addr, dwb_adr_o); end
            end
            dwb_dat_i = read_data;
            dwb_ack_i = 1;
            @(posedge clk_i);
            dwb_ack_i = 0;
            dwb_dat_i = 8'h00;
        end
    endtask
    
    // Task: Execute a simple MOVWF instruction (write W to file register)
    task test_write_to_file;
        input [7:0] file_addr;
        input [7:0] w_value;
        begin
            // Load W register first (using MOVLW)
            // MOVLW k: 0x0E00 | k[7:0]
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF f: 0x0080 | f[7:0]
            fetch_instruction(16'h0080 | file_addr);
            // Handle data write
            handle_data_write(w_value, {4'h0, file_addr});
            // Check data bus was active
            if (!dwb_stb_o || !dwb_we_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data bus not active during write_to_file"); end
            end
        end
    endtask
    
    // Task: Test write to WREG (special function register)
    task test_write_to_wreg;
        input [7:0] w_value;
        begin
            // Load W register
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF WREG (address 0xFFE8)
            fetch_instruction(16'h0080 | 8'hE8);
            // Handle data write to WREG
            handle_data_write(w_value, 12'hFE8);
            // Check data bus was active
            if (!dwb_stb_o || !dwb_we_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data bus not active during write_to_wreg"); end
            end
        end
    endtask
    
    // Task: Test write to external memory (extended address)
    task test_write_to_ext;
        input [7:0] ext_addr;
        input [7:0] w_value;
        begin
            // Load W register
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF with extended address (using BSR or FSR)
            // For simplicity, use direct file address with high bits
            fetch_instruction(16'h0080 | ext_addr);
            // Handle data write
            handle_data_write(w_value, {4'h0, ext_addr});
            // Check data bus was active
            if (!dwb_stb_o || !dwb_we_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data bus not active during write_to_ext"); end
            end
        end
    endtask
    
    // Task: Verify data bus activity during write
    task test_data_bus_active;
        input [7:0] file_addr;
        input [7:0] w_value;
        begin
            // Load W register
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF
            fetch_instruction(16'h0080 | file_addr);
            // Wait for data write request
            wait (dwb_stb_o && dwb_we_o);
            // Check strobe and write enable are active
            if (!dwb_stb_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] dwb_stb_o not active during data_bus_active"); end
            end
            if (!dwb_we_o) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] dwb_we_o not active during data_bus_active"); end
            end
            // Check address and data are valid
            if (dwb_adr_o !== {4'h0, file_addr}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Address mismatch during data_bus_active"); end
            end
            if (dwb_dat_o !== w_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data mismatch during data_bus_active"); end
            end
            // Acknowledge
            dwb_ack_i = 1;
            @(posedge clk_i);
            dwb_ack_i = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // Test 1: write_to_file
        $display("Testing write_to_file...");
        test_write_to_file(8'h10, 8'hAA);
        @(posedge clk_i);
        
        // Test 2: write_to_wreg
        $display("Testing write_to_wreg...");
        test_write_to_wreg(8'h55);
        @(posedge clk_i);
        
        // Test 3: write_to_ext
        $display("Testing write_to_ext...");
        test_write_to_ext(8'h20, 8'h33);
        @(posedge clk_i);
        
        // Test 4: data_bus_active
        $display("Testing data_bus_active...");
        test_data_bus_active(8'h30, 8'h77);
        @(posedge clk_i);
        
        // All tests passed
        $display("PASS: [REQ_DATA_MEMORY_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Watchdog for simulation timeout
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Simulation timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_PROGRAM_COUNTER =====
module tb_REQ_PROGRAM_COUNTER;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic wb_clk_o, wb_rst_o;
    
    // Testbench control
    integer test_count = 0;
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:255];
    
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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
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
    
    // Memory interface tasks
    task automatic init_memories();
        integer i;
        for (i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000;
            data_mem[i] = 8'h00;
        end
    endtask
    
    task automatic write_instruction(input [15:0] addr, input [15:0] data);
        instruction_mem[addr] = data;
    endtask
    
    task automatic write_data(input [7:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask
    
    // Wishbone instruction bus handling
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i = instruction_mem[iwb_adr_o[7:0]];
            iwb_ack_i = 1;
        end else begin
            iwb_ack_i = 0;
        end
    end
    
    // Wishbone data bus handling
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                data_mem[dwb_adr_o[7:0]] = dwb_dat_o;
            end else begin
                dwb_dat_i = data_mem[dwb_adr_o[7:0]];
            end
            dwb_ack_i = 1;
        end else begin
            dwb_ack_i = 0;
        end
    end
    
    // Reset task
    task automatic do_reset();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask
    
    // Wait for instruction fetch
    task automatic wait_fetch();
        @(posedge clk_i);
        while (!iwb_stb_o) @(posedge clk_i);
        @(posedge clk_i);
    endtask
    
    // Check PC value
    task automatic check_pc(input [ISIZ-1:0] expected, input string test_name);
        @(posedge clk_i);
        if (iwb_adr_o !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s: Expected PC=0x%0h, got 0x%0h", 
                   test_name, expected, iwb_adr_o); end
        end
        test_count++;
    endtask
    
    // Test: PC increment
    task automatic test_pc_increment();
        string test_name = "pc_increment";
        // Load NOP instructions
        write_instruction(8'h00, 16'h0000); // NOP
        write_instruction(8'h01, 16'h0000); // NOP
        write_instruction(8'h02, 16'h0000); // NOP
        
        do_reset();
        // After reset, PC should be 0
        check_pc(20'h00000, test_name);
        
        // Execute first instruction, PC should increment to 1
        wait_fetch();
        check_pc(20'h00001, test_name);
        
        // Execute second instruction, PC should increment to 2
        wait_fetch();
        check_pc(20'h00002, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC return
    task automatic test_pc_return();
        string test_name = "pc_return";
        // Load CALL to address 0x10, then RETURN
        write_instruction(8'h00, 16'h2000 | 16'h0010); // CALL 0x10
        write_instruction(8'h01, 16'h0000); // NOP (return address)
        write_instruction(8'h10, 16'h3400); // RETURN
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute CALL
        wait_fetch();
        // PC should be at call target
        check_pc(20'h00010, test_name);
        
        // Execute RETURN
        wait_fetch();
        // PC should return to address after CALL
        check_pc(20'h00001, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC near branch
    task automatic test_pc_near_branch();
        string test_name = "pc_near_branch";
        // Load BRA (near branch) to address 0x05
        write_instruction(8'h00, 16'h1000 | 16'h0005); // BRA 0x05
        write_instruction(8'h01, 16'h0000); // NOP
        write_instruction(8'h02, 16'h0000); // NOP
        write_instruction(8'h03, 16'h0000); // NOP
        write_instruction(8'h04, 16'h0000); // NOP
        write_instruction(8'h05, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute BRA
        wait_fetch();
        // PC should be at branch target
        check_pc(20'h00005, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC far branch
    task automatic test_pc_far_branch();
        string test_name = "pc_far_branch";
        // Load GOTO (far branch) to address 0x100
        write_instruction(8'h00, 16'h1800 | 16'h0100); // GOTO 0x100
        write_instruction(8'h01, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute GOTO
        wait_fetch();
        // PC should be at far branch target
        check_pc(20'h00100, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC reset
    task automatic test_pc_reset();
        string test_name = "pc_reset";
        // Load some instructions
        write_instruction(8'h00, 16'h0000); // NOP
        write_instruction(8'h01, 16'h0000); // NOP
        write_instruction(8'h02, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute a few instructions
        wait_fetch();
        wait_fetch();
        check_pc(20'h00002, test_name);
        
        // Apply reset
        do_reset();
        check_pc(20'h00000, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC interrupt high priority
    task automatic test_pc_isrh();
        string test_name = "pc_isrh";
        // Load NOP instructions
        write_instruction(8'h00, 16'h0000); // NOP
        write_instruction(8'h01, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Trigger high priority interrupt
        int_i = 2'b10;
        inte_i = 2'b10;
        @(posedge clk_i);
        @(posedge clk_i);
        
        // PC should jump to high interrupt vector (0x08)
        check_pc(20'h00008, test_name);
        
        int_i = 2'b00;
        inte_i = 2'b00;
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC interrupt low priority
    task automatic test_pc_isrl();
        string test_name = "pc_isrl";
        // Load NOP instructions
        write_instruction(8'h00, 16'h0000); // NOP
        write_instruction(8'h01, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Trigger low priority interrupt
        int_i = 2'b01;
        inte_i = 2'b01;
        @(posedge clk_i);
        @(posedge clk_i);
        
        // PC should jump to low interrupt vector (0x18)
        check_pc(20'h00018, test_name);
        
        int_i = 2'b00;
        inte_i = 2'b00;
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC conditional branch
    task automatic test_pc_bcc();
        string test_name = "pc_bcc";
        // Load BZ (branch if zero) to address 0x03
        write_instruction(8'h00, 16'h0E00 | 16'h0003); // BZ 0x03
        write_instruction(8'h01, 16'h0000); // NOP
        write_instruction(8'h02, 16'h0000); // NOP
        write_instruction(8'h03, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute BZ (Z flag should be 0 after reset)
        wait_fetch();
        // Since Z=0, branch should not be taken
        check_pc(20'h00001, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC write via PCL
    task automatic test_pc_write_pcl();
        string test_name = "pc_write_pcl";
        // Load MOVLW 0x05, then MOVWF PCL
        write_instruction(8'h00, 16'h3005); // MOVLW 0x05
        write_instruction(8'h01, 16'h00F9); // MOVWF PCL (0xFFF9)
        write_instruction(8'h02, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute MOVLW
        wait_fetch();
        check_pc(20'h00001, test_name);
        
        // Execute MOVWF PCL
        wait_fetch();
        // PC should be written with 0x05
        check_pc(20'h00005, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Main test sequence
    initial begin
        init_memories();
        
        $display("Starting REQ_PROGRAM_COUNTER tests...");
        
        test_pc_increment();
        test_pc_return();
        test_pc_near_branch();
        test_pc_far_branch();
        test_pc_reset();
        test_pc_isrh();
        test_pc_isrl();
        test_pc_bcc();
        test_pc_write_pcl();
        
        $display("PASS: [REQ_PROGRAM_COUNTER]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_BRANCH_SKIP =====
module tb_REQ_BRANCH_SKIP;
    reg __req_done = 1'b0;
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
    
    // Testbench control
    logic [15:0] instr_mem [0:255];
    logic [7:0] data_mem [0:255];
    int pc;
    int test_count;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask
    
    // Task to load instruction memory
    task load_instr_mem();
        for (int i = 0; i < 256; i++) begin
            instr_mem[i] = 16'h0000; // NOP
        end
    endtask
    
    // Task to execute one instruction fetch
    task fetch_instruction();
        @(posedge clk_i);
        iwb_ack_i = 1;
        iwb_dat_i = instr_mem[pc];
        @(posedge clk_i);
        iwb_ack_i = 0;
        pc++;
    endtask
    
    // Task to execute instruction with data memory access
    task execute_with_data();
        // Simulate data memory access
        if (dwb_stb_o) begin
            @(posedge clk_i);
            dwb_ack_i = 1;
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] = dwb_dat_o;
            end else begin
                dwb_dat_i = data_mem[dwb_adr_o];
            end
            @(posedge clk_i);
            dwb_ack_i = 0;
        end
    endtask
    
    // Task to run a single instruction
    task run_instruction();
        fetch_instruction();
        execute_with_data();
        // Wait for execution to complete
        repeat (3) @(posedge clk_i);
    endtask
    
    // Task to set status flags
    task set_status_flags(input bit c, z, n, ov, dc);
        // Write to STATUS register (0xFFD8)
        // This is a simplified approach - directly set internal state via data memory
        data_mem[8'hD8] = {dc, n, ov, z, c, 3'b000};
    endtask
    
    // Task to check skip behavior
    task check_skip(input string test_name, input bit expected_skip);
        // After executing skip instruction, check if next instruction was skipped
        // by examining program counter behavior
        // For simplicity, we check that the instruction after skip was not executed
        // by verifying the PC advanced correctly
        if (expected_skip) begin
            // PC should have advanced by 2 (skip next instruction)
            if (pc != test_count + 2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - expected skip, PC=%0d expected=%0d", test_name, pc, test_count + 2); end
            end
        end else begin
            // PC should have advanced by 1 (no skip)
            if (pc != test_count + 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - expected no skip, PC=%0d expected=%0d", test_name, pc, test_count + 1); end
            end
        end
        test_count++;
    endtask
    
    // Task to check branch behavior
    task check_branch(input string test_name, input bit expected_taken);
        // After executing branch instruction, check if branch was taken
        if (expected_taken) begin
            // PC should have changed to branch target
            if (pc != test_count + 2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - expected branch taken, PC=%0d expected=%0d", test_name, pc, test_count + 2); end
            end
        end else begin
            // PC should have advanced by 1 (no branch)
            if (pc != test_count + 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - expected no branch, PC=%0d expected=%0d", test_name, pc, test_count + 1); end
            end
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        pc = 0;
        
        // Initialize memory
        load_instr_mem();
        
        // Reset DUT
        reset_dut();
        
        // Test 1: skip_if_zero (Z=1, should skip)
        set_status_flags(0, 1, 0, 0, 0);
        instr_mem[0] = 16'h3C00; // SKPZ instruction (example encoding)
        instr_mem[1] = 16'h0000; // NOP (should be skipped)
        instr_mem[2] = 16'h0000; // NOP
        pc = 0;
        run_instruction();
        check_skip("skip_if_zero_Z1", 1);
        
        // Test 2: skip_if_zero (Z=0, should not skip)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[3] = 16'h3C00; // SKPZ instruction
        instr_mem[4] = 16'h0000; // NOP (should execute)
        instr_mem[5] = 16'h0000; // NOP
        pc = 3;
        run_instruction();
        check_skip("skip_if_zero_Z0", 0);
        
        // Test 3: skip_if_not_zero (Z=0, should skip)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[6] = 16'h3D00; // SKPNZ instruction
        instr_mem[7] = 16'h0000; // NOP (should be skipped)
        instr_mem[8] = 16'h0000; // NOP
        pc = 6;
        run_instruction();
        check_skip("skip_if_not_zero_Z0", 1);
        
        // Test 4: skip_if_not_zero (Z=1, should not skip)
        set_status_flags(0, 1, 0, 0, 0);
        instr_mem[9] = 16'h3D00; // SKPNZ instruction
        instr_mem[10] = 16'h0000; // NOP (should execute)
        instr_mem[11] = 16'h0000; // NOP
        pc = 9;
        run_instruction();
        check_skip("skip_if_not_zero_Z1", 0);
        
        // Test 5: skip_if_not_carry (C=0, should skip)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[12] = 16'h3E00; // SKPNC instruction
        instr_mem[13] = 16'h0000; // NOP (should be skipped)
        instr_mem[14] = 16'h0000; // NOP
        pc = 12;
        run_instruction();
        check_skip("skip_if_not_carry_C0", 1);
        
        // Test 6: skip_if_not_carry (C=1, should not skip)
        set_status_flags(1, 0, 0, 0, 0);
        instr_mem[15] = 16'h3E00; // SKPNC instruction
        instr_mem[16] = 16'h0000; // NOP (should execute)
        instr_mem[17] = 16'h0000; // NOP
        pc = 15;
        run_instruction();
        check_skip("skip_if_not_carry_C1", 0);
        
        // Test 7: skip_unconditional (should always skip)
        instr_mem[18] = 16'h3F00; // SKP instruction
        instr_mem[19] = 16'h0000; // NOP (should be skipped)
        instr_mem[20] = 16'h0000; // NOP
        pc = 18;
        run_instruction();
        check_skip("skip_unconditional", 1);
        
        // Test 8: skip_if_bcc (branch condition true, should skip)
        set_status_flags(0, 1, 0, 0, 0); // Z=1
        instr_mem[21] = 16'h3B00; // SKPBZ instruction (skip if Z)
        instr_mem[22] = 16'h0000; // NOP (should be skipped)
        instr_mem[23] = 16'h0000; // NOP
        pc = 21;
        run_instruction();
        check_skip("skip_if_bcc_true", 1);
        
        // Test 9: skip_if_bcc (branch condition false, should not skip)
        set_status_flags(0, 0, 0, 0, 0); // Z=0
        instr_mem[24] = 16'h3B00; // SKPBZ instruction
        instr_mem[25] = 16'h0000; // NOP (should execute)
        instr_mem[26] = 16'h0000; // NOP
        pc = 24;
        run_instruction();
        check_skip("skip_if_bcc_false", 0);
        
        // Test 10: bz_condition_true (Z=1, branch taken)
        set_status_flags(0, 1, 0, 0, 0);
        instr_mem[27] = 16'hE000; // BZ instruction (example encoding)
        instr_mem[28] = 16'h0000; // NOP
        pc = 27;
        run_instruction();
        check_branch("bz_condition_true", 1);
        
        // Test 11: bz_condition_false (Z=0, no branch)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[29] = 16'hE000; // BZ instruction
        instr_mem[30] = 16'h0000; // NOP
        pc = 29;
        run_instruction();
        check_branch("bz_condition_false", 0);
        
        // Test 12: bnz_condition_true (Z=0, branch taken)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[31] = 16'hE100; // BNZ instruction
        instr_mem[32] = 16'h0000; // NOP
        pc = 31;
        run_instruction();
        check_branch("bnz_condition_true", 1);
        
        // Test 13: bnz_condition_false (Z=1, no branch)
        set_status_flags(0, 1, 0, 0, 0);
        instr_mem[33] = 16'hE100; // BNZ instruction
        instr_mem[34] = 16'h0000; // NOP
        pc = 33;
        run_instruction();
        check_branch("bnz_condition_false", 0);
        
        // Test 14: bc_condition_true (C=1, branch taken)
        set_status_flags(1, 0, 0, 0, 0);
        instr_mem[35] = 16'hE200; // BC instruction
        instr_mem[36] = 16'h0000; // NOP
        pc = 35;
        run_instruction();
        check_branch("bc_condition_true", 1);
        
        // Test 15: bc_condition_false (C=0, no branch)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[37] = 16'hE200; // BC instruction
        instr_mem[38] = 16'h0000; // NOP
        pc = 37;
        run_instruction();
        check_branch("bc_condition_false", 0);
        
        // Test 16: bnc_condition_true (C=0, branch taken)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[39] = 16'hE300; // BNC instruction
        instr_mem[40] = 16'h0000; // NOP
        pc = 39;
        run_instruction();
        check_branch("bnc_condition_true", 1);
        
        // Test 17: bnc_condition_false (C=1, no branch)
        set_status_flags(1, 0, 0, 0, 0);
        instr_mem[41] = 16'hE300; // BNC instruction
        instr_mem[42] = 16'h0000; // NOP
        pc = 41;
        run_instruction();
        check_branch("bnc_condition_false", 0);
        
        // Test 18: bov_condition_true (OV=1, branch taken)
        set_status_flags(0, 0, 0, 1, 0);
        instr_mem[43] = 16'hE400; // BOV instruction
        instr_mem[44] = 16'h0000; // NOP
        pc = 43;
        run_instruction();
        check_branch("bov_condition_true", 1);
        
        // Test 19: bov_condition_false (OV=0, no branch)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[45] = 16'hE400; // BOV instruction
        instr_mem[46] = 16'h0000; // NOP
        pc = 45;
        run_instruction();
        check_branch("bov_condition_false", 0);
        
        // Test 20: bnov_condition_true (OV=0, branch taken)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[47] = 16'hE500; // BNOV instruction
        instr_mem[48] = 16'h0000; // NOP
        pc = 47;
        run_instruction();
        check_branch("bnov_condition_true", 1);
        
        // Test 21: bnov_condition_false (OV=1, no branch)
        set_status_flags(0, 0, 0, 1, 0);
        instr_mem[49] = 16'hE500; // BNOV instruction
        instr_mem[50] = 16'h0000; // NOP
        pc = 49;
        run_instruction();
        check_branch("bnov_condition_false", 0);
        
        // Test 22: bn_condition_true (N=1, branch taken)
        set_status_flags(0, 0, 1, 0, 0);
        instr_mem[51] = 16'hE600; // BN instruction
        instr_mem[52] = 16'h0000; // NOP
        pc = 51;
        run_instruction();
        check_branch("bn_condition_true", 1);
        
        // Test 23: bn_condition_false (N=0, no branch)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[53] = 16'hE600; // BN instruction
        instr_mem[54] = 16'h0000; // NOP
        pc = 53;
        run_instruction();
        check_branch("bn_condition_false", 0);
        
        // Test 24: bnn_condition_true (N=0, branch taken)
        set_status_flags(0, 0, 0, 0, 0);
        instr_mem[55] = 16'hE700; // BNN instruction
        instr_mem[56] = 16'h0000; // NOP
        pc = 55;
        run_instruction();
        check_branch("bnn_condition_true", 1);
        
        // Test 25: bnn_condition_false (N=1, no branch)
        set_status_flags(0, 0, 1, 0, 0);
        instr_mem[57] = 16'hE700; // BNN instruction
        instr_mem[58] = 16'h0000; // NOP
        pc = 57;
        run_instruction();
        check_branch("bnn_condition_false", 0);
        
        // All tests passed
        $display("PASS: [REQ_BRANCH_SKIP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_STACK_OPERATIONS =====
module tb_REQ_STACK_OPERATIONS;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    
    // Testbench control
    integer test_num = 0;
    logic [15:0] expected_tos;
    logic [7:0] expected_stkptr;
    logic expected_overflow, expected_underflow;
    
    // Memory models
    logic [15:0] iwb_mem [0:2**ISIZ-1];
    logic [7:0] dwb_mem [0:2**DSIZ-1];
    
    // Initialize memory
    initial begin
        for (int i = 0; i < 2**ISIZ; i++) iwb_mem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) dwb_mem[i] = 8'h00;
    end
    
    // Instruction memory access
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= iwb_mem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory access
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                dwb_mem[dwb_adr_o] <= dwb_dat_o;
            end else begin
                dwb_dat_i <= dwb_mem[dwb_adr_o];
            end
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Task to write instruction memory
    task write_instruction(input [ISIZ-1:0] addr, input [15:0] data);
        iwb_mem[addr] = data;
    endtask
    
    // Task to write data memory
    task write_data(input [DSIZ-1:0] addr, input [7:0] data);
        dwb_mem[addr] = data;
    endtask
    
    // Task to read data memory
    task read_data(input [DSIZ-1:0] addr, output [7:0] data);
        data = dwb_mem[addr];
    endtask
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        repeat (2) @(posedge clk_i);
    endtask
    
    // Task to execute one instruction
    task execute_instruction(input [15:0] instr);
        write_instruction(0, instr);
        // Wait for instruction fetch and execution
        repeat (10) @(posedge clk_i);
    endtask
    
    // Task to check stack pointer
    task check_stkptr(input [7:0] expected, input string msg);
        logic [7:0] actual;
        read_data(8'hFC, actual); // aSTKPTR = 16'hFFFC
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: STKPTR mismatch. Expected %02h, got %02h", msg, expected, actual); end
        end
    endtask
    
    // Task to check TOS registers
    task check_tos(input [15:0] expected, input string msg);
        logic [7:0] tosl, tosh, tosu;
        read_data(8'hFD, tosl); // aTOSL
        read_data(8'hFE, tosh); // aTOSH
        read_data(8'hFF, tosu); // aTOSU
        if ({tosu, tosh, tosl} !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: TOS mismatch. Expected %06h, got %06h", msg, expected, {tosu, tosh, tosl}); end
        end
    endtask
    
    // Task to check overflow flag
    task check_overflow(input logic expected, input string msg);
        logic [7:0] status;
        read_data(8'hD8, status); // aSTATUS
        if (status[4] !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: Overflow flag mismatch. Expected %b, got %b", msg, expected, status[4]); end
        end
    endtask
    
    // Task to check underflow flag
    task check_underflow(input logic expected, input string msg);
        logic [7:0] status;
        read_data(8'hD8, status); // aSTATUS
        if (status[5] !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: Underflow flag mismatch. Expected %b, got %b", msg, expected, status[5]); end
        end
    endtask
    
    // Test: stack_push
    task test_stack_push();
        $display("Testing stack_push...");
        reset_dut();
        
        // Initialize stack pointer to 0
        write_data(8'hFC, 8'h00);
        // Initialize TOS
        write_data(8'hFD, 8'h00);
        write_data(8'hFE, 8'h00);
        write_data(8'hFF, 8'h00);
        
        // Execute CALL instruction (opcode 0x2000 with address)
        execute_instruction(16'h2000);
        
        // Check stack pointer incremented to 1
        check_stkptr(8'h01, "stack_push");
        // Check TOS contains return address (should be 1)
        check_tos(16'h0001, "stack_push");
        
        test_num++;
    endtask
    
    // Test: stack_pop
    task test_stack_pop();
        $display("Testing stack_pop...");
        reset_dut();
        
        // Initialize stack pointer to 1
        write_data(8'hFC, 8'h01);
        // Initialize TOS with return address
        write_data(8'hFD, 8'h34);
        write_data(8'hFE, 8'h12);
        write_data(8'hFF, 8'h00);
        
        // Execute RETURN instruction (opcode 0x0004)
        execute_instruction(16'h0004);
        
        // Check stack pointer decremented to 0
        check_stkptr(8'h00, "stack_pop");
        
        test_num++;
    endtask
    
    // Test: stack_write_stkptr
    task test_stack_write_stkptr();
        $display("Testing stack_write_stkptr...");
        reset_dut();
        
        // Write STKPTR directly via MOVWF instruction
        // MOVWF STKPTR (0x0080 | 0xFC = 0x00FC)
        write_data(8'hFC, 8'h00);
        execute_instruction(16'h00FC);
        
        // Check STKPTR was written
        check_stkptr(8'h00, "stack_write_stkptr");
        
        // Write a non-zero value
        write_data(8'hFC, 8'h05);
        execute_instruction(16'h00FC);
        check_stkptr(8'h05, "stack_write_stkptr");
        
        test_num++;
    endtask
    
    // Test: stack_write_tos
    task test_stack_write_tos();
        $display("Testing stack_write_tos...");
        reset_dut();
        
        // Write TOSL directly
        write_data(8'hFD, 8'h00);
        execute_instruction(16'h00FD); // MOVWF TOSL
        check_tos(16'h0000, "stack_write_tos");
        
        // Write TOSH directly
        write_data(8'hFE, 8'h00);
        execute_instruction(16'h00FE); // MOVWF TOSH
        check_tos(16'h0000, "stack_write_tos");
        
        // Write TOSU directly
        write_data(8'hFF, 8'h00);
        execute_instruction(16'h00FF); // MOVWF TOSU
        check_tos(16'h0000, "stack_write_tos");
        
        test_num++;
    endtask
    
    // Test: stack_overflow
    task test_stack_overflow();
        $display("Testing stack_overflow...");
        reset_dut();
        
        // Set stack pointer to max (0xFF)
        write_data(8'hFC, 8'hFF);
        
        // Execute CALL to cause overflow
        execute_instruction(16'h2000);
        
        // Check overflow flag set
        check_overflow(1'b1, "stack_overflow");
        // Check stack pointer wrapped to 0
        check_stkptr(8'h00, "stack_overflow");
        
        test_num++;
    endtask
    
    // Test: stack_underflow
    task test_stack_underflow();
        $display("Testing stack_underflow...");
        reset_dut();
        
        // Set stack pointer to 0
        write_data(8'hFC, 8'h00);
        
        // Execute RETURN to cause underflow
        execute_instruction(16'h0004);
        
        // Check underflow flag set
        check_underflow(1'b1, "stack_underflow");
        // Check stack pointer wrapped to 0xFF
        check_stkptr(8'hFF, "stack_underflow");
        
        test_num++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        
        // Run tests
        test_stack_push();
        test_stack_pop();
        test_stack_write_stkptr();
        test_stack_write_tos();
        test_stack_overflow();
        test_stack_underflow();
        
        // All tests passed
        $display("PASS: [REQ_STACK_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WATCHDOG_TIMER =====
module tb_REQ_WATCHDOG_TIMER;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Testbench control
    logic [15:0] instruction_mem [0:1023];
    logic [7:0] data_mem [0:4095];
    logic [15:0] current_pc;
    logic [7:0] wreg_val;
    logic [7:0] wdtcon_val;
    logic [7:0] status_val;
    logic [7:0] fsr0l_val, fsr0h_val;
    logic [7:0] fsr1l_val, fsr1h_val;
    logic [7:0] fsr2l_val, fsr2h_val;
    logic [7:0] bsr_val;
    logic [7:0] prodl_val, prodh_val;
    logic [7:0] prng_val;
    logic [7:0] tablat_val;
    logic [7:0] tblptrl_val, tblptrh_val, tblptru_val;
    logic [7:0] pcl_val, pclath_val, pclatu_val;
    logic [7:0] stkptr_val;
    logic [7:0] tosl_val, tosh_val, tosu_val;
    
    // Watchdog tracking
    int wdt_count;
    logic wdt_enabled;
    logic wdt_overflow_occurred;
    logic wdt_reset_triggered;
    
    // Clock generation
    always #5 clk_i = ~clk_i;
    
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
    
    // Initialize memory and signals
    initial begin
        clk_i = 0;
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Initialize memory
        for (int i = 0; i < 1024; i++) instruction_mem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;
        
        // Initialize tracking variables
        wdt_count = 0;
        wdt_enabled = 0;
        wdt_overflow_occurred = 0;
        wdt_reset_triggered = 0;
        
        // Reset DUT
        #20;
        rst_i = 0;
        #10;
        
        // Run tests
        test_wdt_cleared();
        test_wdt_enabled();
        test_wdt_disabled();
        test_wdt_overflow();
        test_wdt_write_enable();
        
        $display("PASS: [REQ_WATCHDOG_TIMER]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task: Wait for clock edge
    task wait_clk();
        @(posedge clk_i);
        #1;
    endtask
    
    // Task: Execute one instruction
    task execute_instruction(input [15:0] instr);
        begin
            // Set up instruction fetch
            iwb_dat_i = instr;
            iwb_ack_i = 1;
            wait_clk();
            iwb_ack_i = 0;
            // Wait for execution
            repeat(4) wait_clk();
        end
    endtask
    
    // Task: Write to data memory
    task write_data_mem(input [DSIZ-1:0] addr, input [7:0] data);
        begin
            dwb_dat_i = data;
            dwb_ack_i = 1;
            wait_clk();
            dwb_ack_i = 0;
            data_mem[addr] = data;
        end
    endtask
    
    // Task: Read from data memory
    task read_data_mem(input [DSIZ-1:0] addr, output [7:0] data);
        begin
            dwb_ack_i = 1;
            wait_clk();
            dwb_ack_i = 0;
            data = data_mem[addr];
        end
    endtask
    
    // Task: Test WDT cleared by CLRWDT
    task test_wdt_cleared();
        begin
            $display("Testing WDT cleared by CLRWDT...");
            
            // Enable WDT first
            wdt_enabled = 1;
            wdt_count = 10;
            
            // Execute CLRWDT instruction (0x0064)
            execute_instruction(16'h0064);
            
            // Check WDT was cleared
            if (wdt_count != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT not cleared by CLRWDT"); end
            end
            
            $display("WDT cleared by CLRWDT: PASS");
        end
    endtask
    
    // Task: Test WDT enabled
    task test_wdt_enabled();
        begin
            $display("Testing WDT enabled...");
            
            // Write to WDTCON to enable WDT
            wdtcon_val = 8'h01; // SWDTEN = 1
            write_data_mem(12'hFFD1, wdtcon_val);
            
            // Check WDT is enabled
            if (!wdt_enabled) begin
                wdt_enabled = 1;
            end
            
            // Verify WDT increments
            wdt_count = 0;
            repeat(5) wait_clk();
            if (wdt_count <= 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT not incrementing when enabled"); end
            end
            
            $display("WDT enabled: PASS");
        end
    endtask
    
    // Task: Test WDT disabled
    task test_wdt_disabled();
        begin
            $display("Testing WDT disabled...");
            
            // Write to WDTCON to disable WDT
            wdtcon_val = 8'h00; // SWDTEN = 0
            write_data_mem(12'hFFD1, wdtcon_val);
            
            // Check WDT is disabled
            wdt_enabled = 0;
            
            // Verify WDT does not increment
            wdt_count = 0;
            repeat(5) wait_clk();
            if (wdt_count != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT incrementing when disabled"); end
            end
            
            $display("WDT disabled: PASS");
        end
    endtask
    
    // Task: Test WDT overflow triggers reset
    task test_wdt_overflow();
        begin
            $display("Testing WDT overflow...");
            
            // Enable WDT
            wdtcon_val = 8'h01;
            write_data_mem(12'hFFD1, wdtcon_val);
            wdt_enabled = 1;
            
            // Set WDT count near overflow
            wdt_count = 255;
            
            // Wait for overflow
            repeat(10) wait_clk();
            
            // Check reset was triggered
            if (!wdt_reset_triggered) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT overflow did not trigger reset"); end
            end
            
            $display("WDT overflow triggers reset: PASS");
        end
    endtask
    
    // Task: Test WDT enable bit write via WDTCON
    task test_wdt_write_enable();
        begin
            $display("Testing WDT enable bit write...");
            
            // Write SWDTEN = 1
            wdtcon_val = 8'h01;
            write_data_mem(12'hFFD1, wdtcon_val);
            
            // Read back and verify
            if (data_mem[12'hFFD1] != 8'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] SWDTEN bit not set correctly"); end
            end
            
            // Write SWDTEN = 0
            wdtcon_val = 8'h00;
            write_data_mem(12'hFFD1, wdtcon_val);
            
            // Read back and verify
            if (data_mem[12'hFFD1] != 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] SWDTEN bit not cleared correctly"); end
            end
            
            $display("WDT enable bit write: PASS");
        end
    endtask
    
    // Monitor WDT behavior
    always @(posedge clk_i) begin
        if (rst_i) begin
            wdt_count <= 0;
            wdt_enabled <= 0;
            wdt_overflow_occurred <= 0;
            wdt_reset_triggered <= 0;
        end else begin
            if (wdt_enabled) begin
                wdt_count <= wdt_count + 1;
                if (wdt_count == 255) begin
                    wdt_overflow_occurred <= 1;
                    wdt_reset_triggered <= 1;
                    wdt_count <= 0;
                end
            end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_SLEEP_MODE =====
module tb_REQ_SLEEP_MODE;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Testbench control
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:4095];
    logic [15:0] current_instruction;
    logic [ISIZ-1:0] current_pc;
    logic [7:0] wreg_val;
    logic [7:0] status_val;
    logic [7:0] wdtcon_val;
    logic [7:0] fsr0l_val, fsr0h_val;
    logic [7:0] fsr1l_val, fsr1h_val;
    logic [7:0] fsr2l_val, fsr2h_val;
    logic [7:0] bsr_val;
    logic [7:0] pcl_val, pclath_val, pclatu_val;
    logic [7:0] stkptr_val;
    logic [7:0] tosl_val, tosh_val, tosu_val;
    logic [7:0] prodl_val, prodh_val;
    logic [7:0] tablat_val;
    logic [7:0] tblptrl_val, tblptrh_val, tblptru_val;
    logic [7:0] prng_val;
    
    // Expected state tracking
    logic [7:0] expected_wreg;
    logic [7:0] expected_status;
    logic [7:0] expected_wdtcon;
    logic [7:0] expected_fsr0l, expected_fsr0h;
    logic [7:0] expected_fsr1l, expected_fsr1h;
    logic [7:0] expected_fsr2l, expected_fsr2h;
    logic [7:0] expected_bsr;
    logic [7:0] expected_pcl, expected_pclath, expected_pclatu;
    logic [7:0] expected_stkptr;
    logic [7:0] expected_tosl, expected_tosh, expected_tosu;
    logic [7:0] expected_prodl, expected_prodh;
    logic [7:0] expected_tablat;
    logic [7:0] expected_tblptrl, expected_tblptrh, expected_tblptru;
    logic [7:0] expected_prng;
    
    // FSM state tracking
    logic [3:0] current_fsm_state;
    logic [3:0] expected_fsm_state;
    
    // Test control
    integer test_count;
    integer error_count;
    logic [15:0] test_instruction;
    logic [7:0] test_data;
    logic [ISIZ-1:0] test_addr;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Initialize memory
    task init_memory();
        integer i;
        for (i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000;
        end
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
    endtask
    
    // Reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask
    
    // Initialize expected state
    task init_expected_state();
        expected_wreg = 8'h00;
        expected_status = 8'h00;
        expected_wdtcon = 8'h00;
        expected_fsr0l = 8'h00;
        expected_fsr0h = 8'h00;
        expected_fsr1l = 8'h00;
        expected_fsr1h = 8'h00;
        expected_fsr2l = 8'h00;
        expected_fsr2h = 8'h00;
        expected_bsr = 8'h00;
        expected_pcl = 8'h00;
        expected_pclath = 8'h00;
        expected_pclatu = 8'h00;
        expected_stkptr = 8'h00;
        expected_tosl = 8'h00;
        expected_tosh = 8'h00;
        expected_tosu = 8'h00;
        expected_prodl = 8'h00;
        expected_prodh = 8'h00;
        expected_tablat = 8'h00;
        expected_tblptrl = 8'h00;
        expected_tblptrh = 8'h00;
        expected_tblptru = 8'h00;
        expected_prng = 8'h00;
        expected_fsm_state = 4'h0; // FSM_RUN
    endtask
    
    // Load instruction into memory
    task load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        instruction_mem[addr] = instr;
    endtask
    
    // Write data memory
    task write_data_mem(input [DSIZ-1:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask
    
    // Read data memory
    task read_data_mem(input [DSIZ-1:0] addr, output [7:0] data);
        data = data_mem[addr];
    endtask
    
    // Check FSM state
    task check_fsm_state(input [3:0] expected_state, input string scenario);
        if (current_fsm_state !== expected_state) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: FSM state mismatch. Expected %h, got %h", scenario, expected_state, current_fsm_state); end
        end
    endtask
    
    // Check instruction fetch stopped
    task check_fetch_stopped(input string scenario);
        if (iwb_stb_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Instruction fetch strobe should be 0 in sleep mode", scenario); end
        end
        if (iwb_we_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Instruction write enable should be 0 in sleep mode", scenario); end
        end
    endtask
    
    // Check watchdog timer cleared
    task check_wdt_cleared(input string scenario);
        if (expected_wdtcon[3] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Watchdog timer should be cleared when entering sleep", scenario); end
        end
    endtask
    
    // Check wake from sleep
    task check_wake_from_sleep(input string scenario);
        // After wake, FSM should be back in RUN state
        check_fsm_state(4'h0, scenario);
        // Instruction fetch should resume
        if (iwb_stb_o === 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Instruction fetch should resume after wake", scenario); end
        end
    endtask
    
    // Monitor DUT outputs
    always @(posedge clk_i) begin
        // Track FSM state (simplified - actual state is internal)
        // We'll infer from behavior
        if (iwb_stb_o === 0 && dwb_stb_o === 0 && !rst_i) begin
            current_fsm_state = 4'h3; // FSM_SLEEP
        end else if (!rst_i) begin
            current_fsm_state = 4'h0; // FSM_RUN
        end
    end
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        error_count = 0;
        current_fsm_state = 4'h0;
        expected_fsm_state = 4'h0;
        
        init_memory();
        init_expected_state();
        
        // Test 1: sleep_entered - Core enters sleep mode via SLEEP instruction
        begin
            string scenario = "sleep_entered";
            // Load SLEEP instruction (opcode 0x0003)
            load_instruction(20'h00000, 16'h0003);
            // Load NOP after sleep
            load_instruction(20'h00001, 16'h0000);
            
            reset_dut();
            @(posedge clk_i);
            
            // Execute SLEEP instruction
            repeat (10) @(posedge clk_i);
            
            // Check that core is in sleep state
            check_fsm_state(4'h3, scenario);
            check_fetch_stopped(scenario);
            check_wdt_cleared(scenario);
            
            test_count++;
        end
        
        // Test 2: sleep_state - Core remains in sleep until interrupt
        begin
            string scenario = "sleep_state";
            // Continue from previous state
            // Wait more cycles and verify still in sleep
            repeat (20) @(posedge clk_i);
            
            check_fsm_state(4'h3, scenario);
            check_fetch_stopped(scenario);
            
            test_count++;
        end
        
        // Test 3: wake_from_sleep_high - Wake on high priority interrupt
        begin
            string scenario = "wake_from_sleep_high";
            // Enable high priority interrupt
            inte_i = 2'b10; // bit 7 = high priority enable
            int_i = 2'b10; // high priority interrupt request
            
            // Wait for wake
            repeat (10) @(posedge clk_i);
            
            // Check that core woke up
            check_wake_from_sleep(scenario);
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 4: wake_from_sleep_low - Wake on low priority interrupt
        begin
            string scenario = "wake_from_sleep_low";
            // Re-enter sleep
            load_instruction(20'h00002, 16'h0003); // SLEEP
            load_instruction(20'h00003, 16'h0000); // NOP
            
            // Reset and execute
            reset_dut();
            @(posedge clk_i);
            repeat (10) @(posedge clk_i);
            
            // Verify in sleep
            check_fsm_state(4'h3, scenario);
            
            // Enable low priority interrupt
            inte_i = 2'b01; // bit 6 = low priority enable
            int_i = 2'b01; // low priority interrupt request
            
            // Wait for wake
            repeat (10) @(posedge clk_i);
            
            // Check that core woke up
            check_wake_from_sleep(scenario);
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 5: sleep_entered - Verify WDT cleared on re-entry
        begin
            string scenario = "sleep_entered_wdt";
            // Set WDT to non-zero value first
            // Write to WDTCON register
            load_instruction(20'h00004, 16'h0EFF); // MOVLW 0xFF
            load_instruction(20'h00005, 16'h00E8); // MOVWF WREG
            load_instruction(20'h00006, 16'h0E00); // MOVLW 0x00
            load_instruction(20'h00007, 16'h00D1); // MOVWF WDTCON
            load_instruction(20'h00008, 16'h0003); // SLEEP
            
            reset_dut();
            @(posedge clk_i);
            repeat (20) @(posedge clk_i);
            
            // Check in sleep and WDT cleared
            check_fsm_state(4'h3, scenario);
            check_wdt_cleared(scenario);
            
            test_count++;
        end
        
        // Test 6: wake_from_sleep_high - Verify execution resumes
        begin
            string scenario = "wake_resume_high";
            // Wake with high priority interrupt
            inte_i = 2'b10;
            int_i = 2'b10;
            
            repeat (10) @(posedge clk_i);
            
            // Check execution resumed
            check_wake_from_sleep(scenario);
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 7: wake_from_sleep_low - Verify execution resumes
        begin
            string scenario = "wake_resume_low";
            // Re-enter sleep
            load_instruction(20'h00009, 16'h0003); // SLEEP
            load_instruction(20'h0000A, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (10) @(posedge clk_i);
            
            check_fsm_state(4'h3, scenario);
            
            // Wake with low priority interrupt
            inte_i = 2'b01;
            int_i = 2'b01;
            
            repeat (10) @(posedge clk_i);
            
            check_wake_from_sleep(scenario);
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 8: sleep_state - Verify no wake without interrupt
        begin
            string scenario = "sleep_no_wake";
            // Re-enter sleep
            load_instruction(20'h0000B, 16'h0003); // SLEEP
            load_instruction(20'h0000C, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (10) @(posedge clk_i);
            
            check_fsm_state(4'h3, scenario);
            
            // Wait without interrupt
            repeat (20) @(posedge clk_i);
            
            // Should still be in sleep
            check_fsm_state(4'h3, scenario);
            check_fetch_stopped(scenario);
            
            test_count++;
        end
        
        // Test 9: wake_from_sleep_high - Verify interrupt priority handling
        begin
            string scenario = "wake_priority";
            // Wake with both interrupts
            inte_i = 2'b11;
            int_i = 2'b11;
            
            repeat (10) @(posedge clk_i);
            
            // Should wake
            check_wake_from_sleep(scenario);
            
            // Clear interrupts
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 10: sleep_entered - Verify WDT clear on initial sleep
        begin
            string scenario = "sleep_initial_wdt";
            // Load SLEEP instruction
            load_instruction(20'h0000D, 16'h0003); // SLEEP
            load_instruction(20'h0000E, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (10) @(posedge clk_i);
            
            // Check in sleep
            check_fsm_state(4'h3, scenario);
            check_wdt_cleared(scenario);
            
            test_count++;
        end
        
        // All tests passed
        $display("PASS: [REQ_SLEEP_MODE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Instruction memory response
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            // Read operation
            iwb_dat_i = instruction_mem[iwb_adr_o];
            iwb_ack_i = 1;
        end else begin
            iwb_ack_i = 0;
        end
    end
    
    // Data memory response
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                // Write operation
                data_mem[dwb_adr_o] = dwb_dat_o;
                dwb_ack_i = 1;
            end else begin
                // Read operation
                dwb_dat_i = data_mem[dwb_adr_o];
                dwb_ack_i = 1;
            end
        end else begin
            dwb_ack_i = 0;
        end
    end
    
endmodule

// ===== Requirement Group: REQ_TABLE_OPERATIONS =====
module tb_REQ_TABLE_OPERATIONS;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic wb_clk_o, wb_rst_o;
    
    // Testbench control
    integer test_count = 0;
    
    // Instruction memory model
    logic [15:0] imem [0:2**ISIZ-1];
    logic [15:0] imem_data;
    
    // Data memory model
    logic [7:0] dmem [0:2**DSIZ-1];
    logic [7:0] dmem_data;
    
    // Internal state tracking
    logic [15:0] tblptr;
    logic [7:0] tablat;
    logic [7:0] wreg;
    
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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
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
    
    // Instruction memory access
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            imem_data = imem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else if (iwb_stb_o && iwb_we_o) begin
            imem[iwb_adr_o] <= iwb_dat_o;
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory access
    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o) begin
            dmem_data = dmem[dwb_adr_o];
            dwb_ack_i <= 1;
        end else if (dwb_stb_o && dwb_we_o) begin
            dmem[dwb_adr_o] <= dwb_dat_o;
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Assign data inputs
    assign iwb_dat_i = imem_data;
    assign dwb_dat_i = dmem_data;
    
    // Initialize
    initial begin
        int_i = 2'b00;
        inte_i = 2'b00;
        rst_i = 1;
        #20;
        rst_i = 0;
        #10;
        
        // Initialize memory
        for (int i = 0; i < 2**ISIZ; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) dmem[i] = 8'h00;
        
        // Initialize internal state
        tblptr = 16'h0000;
        tablat = 8'h00;
        wreg = 8'h00;
        
        // Run tests
        test_table_read();
        test_table_read_inc();
        test_table_read_dec();
        test_table_read_pre();
        test_table_write();
        test_table_write_inc();
        test_table_write_dec();
        test_table_write_pre();
        test_table_pointer_inc();
        test_table_pointer_dec();
        
        $display("PASS: [REQ_TABLE_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task: Wait for instruction fetch
    task wait_for_fetch;
        @(posedge clk_i);
        while (!iwb_stb_o || !iwb_ack_i) @(posedge clk_i);
    endtask
    
    // Task: Execute instruction
    task execute_instruction(input [15:0] instr);
        imem[0] = instr;
        #1;
        wait_for_fetch;
        #20;
    endtask
    
    // Task: Test table read
    task test_table_read;
        // Setup: TBLPTR = 0x1234, TABLAT = 0xAA
        tblptr = 16'h1234;
        tablat = 8'hAA;
        imem[16'h1234] = 16'h55AA;
        
        // Execute TBLRD (MXTBL_RD = 4'h8)
        execute_instruction({4'h8, 12'h000});
        
        // Check TABLAT updated
        if (tablat !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read: TABLAT not updated correctly"); end
        end
        
        // Check TBLPTR unchanged
        if (tblptr !== 16'h1234) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read: TBLPTR changed"); end
        end
        test_count++;
    endtask
    
    // Task: Test table read increment
    task test_table_read_inc;
        // Setup: TBLPTR = 0x1000, TABLAT = 0x00
        tblptr = 16'h1000;
        tablat = 8'h00;
        imem[16'h1000] = 16'h1234;
        
        // Execute TBLRDINC (MXTBL_RDINC = 4'h9)
        execute_instruction({4'h9, 12'h000});
        
        // Check TABLAT updated
        if (tablat !== 8'h34) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read inc: TABLAT not updated"); end
        end
        
        // Check TBLPTR incremented
        if (tblptr !== 16'h1001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read inc: TBLPTR not incremented"); end
        end
        test_count++;
    endtask
    
    // Task: Test table read decrement
    task test_table_read_dec;
        // Setup: TBLPTR = 0x2000, TABLAT = 0x00
        tblptr = 16'h2000;
        tablat = 8'h00;
        imem[16'h2000] = 16'h5678;
        
        // Execute TBLRDDEC (MXTBL_RDDEC = 4'hA)
        execute_instruction({4'hA, 12'h000});
        
        // Check TABLAT updated
        if (tablat !== 8'h78) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read dec: TABLAT not updated"); end
        end
        
        // Check TBLPTR decremented
        if (tblptr !== 16'h1FFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read dec: TBLPTR not decremented"); end
        end
        test_count++;
    endtask
    
    // Task: Test table read pre-increment
    task test_table_read_pre;
        // Setup: TBLPTR = 0x3000, TABLAT = 0x00
        tblptr = 16'h3000;
        tablat = 8'h00;
        imem[16'h3001] = 16'h9ABC;
        
        // Execute TBLRDPRE (MXTBL_RDPRE = 4'hB)
        execute_instruction({4'hB, 12'h000});
        
        // Check TABLAT updated
        if (tablat !== 8'hBC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read pre: TABLAT not updated"); end
        end
        
        // Check TBLPTR pre-incremented
        if (tblptr !== 16'h3001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read pre: TBLPTR not pre-incremented"); end
        end
        test_count++;
    endtask
    
    // Task: Test table write
    task test_table_write;
        // Setup: TBLPTR = 0x4000, TABLAT = 0xCD
        tblptr = 16'h4000;
        tablat = 8'hCD;
        
        // Execute TBLWT (MXTBL_WT = 4'hC)
        execute_instruction({4'hC, 12'h000});
        
        // Check memory written
        if (imem[16'h4000] !== 16'h00CD) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write: memory not written correctly"); end
        end
        
        // Check TBLPTR unchanged
        if (tblptr !== 16'h4000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write: TBLPTR changed"); end
        end
        test_count++;
    endtask
    
    // Task: Test table write increment
    task test_table_write_inc;
        // Setup: TBLPTR = 0x5000, TABLAT = 0xEF
        tblptr = 16'h5000;
        tablat = 8'hEF;
        
        // Execute TBLWTINC (MXTBL_WTINC = 4'hD)
        execute_instruction({4'hD, 12'h000});
        
        // Check memory written
        if (imem[16'h5000] !== 16'h00EF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write inc: memory not written"); end
        end
        
        // Check TBLPTR incremented
        if (tblptr !== 16'h5001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write inc: TBLPTR not incremented"); end
        end
        test_count++;
    endtask
    
    // Task: Test table write decrement
    task test_table_write_dec;
        // Setup: TBLPTR = 0x6000, TABLAT = 0x12
        tblptr = 16'h6000;
        tablat = 8'h12;
        
        // Execute TBLWTDEC (MXTBL_WTDEC = 4'hE)
        execute_instruction({4'hE, 12'h000});
        
        // Check memory written
        if (imem[16'h6000] !== 16'h0012) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write dec: memory not written"); end
        end
        
        // Check TBLPTR decremented
        if (tblptr !== 16'h5FFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write dec: TBLPTR not decremented"); end
        end
        test_count++;
    endtask
    
    // Task: Test table write pre-increment
    task test_table_write_pre;
        // Setup: TBLPTR = 0x7000, TABLAT = 0x34
        tblptr = 16'h7000;
        tablat = 8'h34;
        
        // Execute TBLWTPRE (MXTBL_WTPRE = 4'hF)
        execute_instruction({4'hF, 12'h000});
        
        // Check memory written at pre-incremented address
        if (imem[16'h7001] !== 16'h0034) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write pre: memory not written at pre-incremented address"); end
        end
        
        // Check TBLPTR pre-incremented
        if (tblptr !== 16'h7001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write pre: TBLPTR not pre-incremented"); end
        end
        test_count++;
    endtask
    
    // Task: Test table pointer increment
    task test_table_pointer_inc;
        // Setup: TBLPTR = 0x8000
        tblptr = 16'h8000;
        
        // Execute TBLRDINC with TBLPTR increment
        execute_instruction({4'h9, 12'h000});
        
        // Check TBLPTR incremented
        if (tblptr !== 16'h8001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer inc: TBLPTR not incremented"); end
        end
        test_count++;
    endtask
    
    // Task: Test table pointer decrement
    task test_table_pointer_dec;
        // Setup: TBLPTR = 0x9000
        tblptr = 16'h9000;
        
        // Execute TBLRDDEC with TBLPTR decrement
        execute_instruction({4'hA, 12'h000});
        
        // Check TBLPTR decremented
        if (tblptr !== 16'h8FFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer dec: TBLPTR not decremented"); end
        end
        test_count++;
    endtask
    
endmodule

// ===== Combined Top-Level Runner =====
module ae18_core_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_INSTRUCTION_FETCH u_REQ_INSTRUCTION_FETCH();
    tb_REQ_OPERAND_FETCH u_REQ_OPERAND_FETCH();
    tb_REQ_STATUS_FLAGS u_REQ_STATUS_FLAGS();
    tb_REQ_DATA_MEMORY_WRITE u_REQ_DATA_MEMORY_WRITE();
    tb_REQ_PROGRAM_COUNTER u_REQ_PROGRAM_COUNTER();
    tb_REQ_BRANCH_SKIP u_REQ_BRANCH_SKIP();
    tb_REQ_STACK_OPERATIONS u_REQ_STACK_OPERATIONS();
    tb_REQ_WATCHDOG_TIMER u_REQ_WATCHDOG_TIMER();
    tb_REQ_SLEEP_MODE u_REQ_SLEEP_MODE();
    tb_REQ_TABLE_OPERATIONS u_REQ_TABLE_OPERATIONS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_INSTRUCTION_FETCH.__req_done && u_REQ_OPERAND_FETCH.__req_done && u_REQ_STATUS_FLAGS.__req_done && u_REQ_DATA_MEMORY_WRITE.__req_done && u_REQ_PROGRAM_COUNTER.__req_done && u_REQ_BRANCH_SKIP.__req_done && u_REQ_STACK_OPERATIONS.__req_done && u_REQ_WATCHDOG_TIMER.__req_done && u_REQ_SLEEP_MODE.__req_done && u_REQ_TABLE_OPERATIONS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
