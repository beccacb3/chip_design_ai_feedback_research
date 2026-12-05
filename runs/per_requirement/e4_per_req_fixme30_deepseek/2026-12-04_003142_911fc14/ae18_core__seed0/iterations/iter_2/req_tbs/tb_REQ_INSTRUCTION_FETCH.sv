`timescale 1ns/1ps

module tb_REQ_INSTRUCTION_FETCH;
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
    
    // Task to reset DUT with extended reset period
    task reset_dut();
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        // Hold reset for 8 clock cycles to ensure full initialization
        repeat (8) @(negedge clk_i);
        rst_i = 0;
        // Wait additional cycles for FSM to stabilize
        repeat (4) @(negedge clk_i);
    endtask
    
    // Task to wait for instruction fetch request with timeout
    task wait_for_fetch(output logic [ISIZ-1:0] addr, input string test_name);
        int timeout_count;
        timeout_count = 0;
        // Wait for strobe on negedge to avoid race
        while (!iwb_stb_o) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Timeout waiting for fetch strobe", test_name);
            end
        end
        // Sample address on negedge
        addr = iwb_adr_o;
        // Check strobe and write enable
        if (iwb_we_o !== 1'b0)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Instruction fetch should not write", test_name);
        if (iwb_sel_o !== 2'b11)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Byte selects should be 2'b11 for instruction fetch", test_name);
        // Provide data on negedge
        iwb_dat_i = instruction_mem[addr];
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
        @(negedge clk_i);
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
        wait_for_fetch(fetch_addr, "fetch_q3");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Expected PC %0h, got %0h", expected_pc, fetch_addr);
        
        // Second fetch (PC should increment)
        expected_pc = 1;
        wait_for_fetch(fetch_addr, "fetch_q3");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Expected PC %0h, got %0h", expected_pc, fetch_addr);
        
        // Third fetch
        expected_pc = 2;
        wait_for_fetch(fetch_addr, "fetch_q3");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Expected PC %0h, got %0h", expected_pc, fetch_addr);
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
        wait_for_fetch(fetch_addr, "fetch_q1");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Expected PC %0h, got %0h", expected_pc, fetch_addr);
        
        // Fetch second instruction
        expected_pc = 1;
        wait_for_fetch(fetch_addr, "fetch_q1");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Expected PC %0h, got %0h", expected_pc, fetch_addr);
    endtask
    
    // Task to test fetch_high_isr (high priority interrupt)
    task test_fetch_high_isr();
        logic [ISIZ-1:0] fetch_addr;
        // Initialize memory
        instruction_mem[0] = 16'h0000;
        instruction_mem[1] = 16'h0000;
        instruction_mem[2] = 16'h0000;
        instruction_mem[8] = 16'h0000; // High priority vector
        instruction_mem[9] = 16'h0000;
        
        reset_dut();
        expected_pc = 0;
        
        // Fetch first instruction
        wait_for_fetch(fetch_addr, "fetch_high_isr");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Expected PC %0h, got %0h", expected_pc, fetch_addr);
        
        // Assert high priority interrupt
        int_i = 2'b10;
        inte_i = 2'b10;
        // Wait for interrupt to be recognized
        repeat (8) @(negedge clk_i);
        
        // Should fetch from interrupt vector (address 8 for high priority)
        expected_pc = 8;
        wait_for_fetch(fetch_addr, "fetch_high_isr");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Expected vector %0h, got %0h", expected_pc, fetch_addr);
        
        // Clear interrupt
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (4) @(negedge clk_i);
    endtask
    
    // Task to test fetch_low_isr (low priority interrupt)
    task test_fetch_low_isr();
        logic [ISIZ-1:0] fetch_addr;
        // Initialize memory
        instruction_mem[0] = 16'h0000;
        instruction_mem[1] = 16'h0000;
        instruction_mem[2] = 16'h0000;
        instruction_mem[16] = 16'h0000; // Low priority vector
        instruction_mem[17] = 16'h0000;
        
        reset_dut();
        expected_pc = 0;
        
        // Fetch first instruction
        wait_for_fetch(fetch_addr, "fetch_low_isr");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Expected PC %0h, got %0h", expected_pc, fetch_addr);
        
        // Assert low priority interrupt
        int_i = 2'b01;
        inte_i = 2'b01;
        // Wait for interrupt to be recognized
        repeat (8) @(negedge clk_i);
        
        // Should fetch from interrupt vector (address 0x10 for low priority)
        expected_pc = 16'h10;
        wait_for_fetch(fetch_addr, "fetch_low_isr");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Expected vector %0h, got %0h", expected_pc, fetch_addr);
        
        // Clear interrupt
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (4) @(negedge clk_i);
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
        wait_for_fetch(fetch_addr, "fetch_table_read");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Expected PC %0h, got %0h", expected_pc, fetch_addr);
        
        // Fetch second instruction
        expected_pc = 1;
        wait_for_fetch(fetch_addr, "fetch_table_read");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Expected PC %0h, got %0h", expected_pc, fetch_addr);
        
        // Fetch third instruction
        expected_pc = 2;
        wait_for_fetch(fetch_addr, "fetch_table_read");
        if (fetch_addr !== expected_pc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Expected PC %0h, got %0h", expected_pc, fetch_addr);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Test timeout");
    end
    
endmodule
