`timescale 1ns/1ps

module tb_REQ_INSTRUCTION_FETCH;
    // Parameters matching DUT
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
    logic [ISIZ-1:0] expected_pc;
    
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
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        @(negedge clk_i);
        rst_i = 0;
        // Wait for DUT to initialize - allow more time for FSM startup
        repeat (30) @(negedge clk_i);
    endtask
    
    // Task to wait for instruction fetch request with timeout
    task wait_for_fetch(output [ISIZ-1:0] addr, output [1:0] sel);
        integer wait_cycles;
        wait_cycles = 0;
        // Wait for strobe with timeout
        while (iwb_stb_o !== 1) begin
            @(negedge clk_i);
            wait_cycles++;
            if (wait_cycles > 200) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Timeout waiting for fetch strobe");
            end
        end
        // Sample address and byte selects
        addr = iwb_adr_o;
        sel = iwb_sel_o;
        // Provide data and ack on next clock edge
        @(posedge clk_i);
        #1; // Small delay to avoid race
        iwb_dat_i = imem[addr];
        iwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        iwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
    endtask
    
    // Task to check fetch_q3 (normal fetch)
    task check_fetch_q3();
        logic [ISIZ-1:0] fetch_addr;
        logic [1:0] fetch_sel;
        
        $display("Checking fetch_q3 (normal fetch)");
        reset_dut();
        
        // Load test instruction at address 0
        imem[0] = 16'h0000; // NOP-like
        expected_pc = 0;
        
        // Start fetch
        @(negedge clk_i);
        wait_for_fetch(fetch_addr, fetch_sel);
        
        // Check address
        if (fetch_addr !== expected_pc) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: address mismatch, expected %h got %h", expected_pc, fetch_addr);
        end
        
        // Check strobe and byte selects
        if (iwb_stb_o !== 1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: strobe not asserted");
        end
        if (iwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: write enable should be 0 for fetch");
        end
        if (fetch_sel !== 2'b11) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: byte selects should be 2'b11, got %b", fetch_sel);
        end
        
        test_count++;
        $display("  fetch_q3 passed");
    endtask
    
    // Task to check fetch_q1 (fetch with increment)
    task check_fetch_q1();
        logic [ISIZ-1:0] fetch_addr1, fetch_addr2;
        logic [1:0] fetch_sel;
        
        $display("Checking fetch_q1 (sequential fetch)");
        reset_dut();
        
        // Load instructions
        imem[0] = 16'h0001;
        imem[1] = 16'h0002;
        expected_pc = 0;
        
        // First fetch
        @(negedge clk_i);
        wait_for_fetch(fetch_addr1, fetch_sel);
        if (fetch_addr1 !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: first fetch address mismatch");
        end
        
        // Wait for next fetch - allow time for instruction execution
        repeat (5) @(negedge clk_i);
        
        // Second fetch should be at address 1
        @(negedge clk_i);
        wait_for_fetch(fetch_addr2, fetch_sel);
        if (fetch_addr2 !== 1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: second fetch address mismatch, expected 1 got %h", fetch_addr2);
        end
        
        test_count++;
        $display("  fetch_q1 passed");
    endtask
    
    // Task to check fetch_high_isr (high priority interrupt vector)
    task check_fetch_high_isr();
        logic [ISIZ-1:0] fetch_addr;
        logic [1:0] fetch_sel;
        
        $display("Checking fetch_high_isr (high priority interrupt)");
        reset_dut();
        
        // Setup interrupt
        int_i = 2'b10; // High priority interrupt
        inte_i = 2'b10; // Enable high priority
        
        // Load ISR vector (typically at address 0x08 for high priority)
        imem[8] = 16'h00FF;
        expected_pc = 8;
        
        // Wait for interrupt fetch - allow time for interrupt detection
        repeat (10) @(negedge clk_i);
        
        // Wait for interrupt fetch
        @(negedge clk_i);
        wait_for_fetch(fetch_addr, fetch_sel);
        
        if (fetch_addr !== 8) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: expected address 8, got %h", fetch_addr);
        end
        
        test_count++;
        $display("  fetch_high_isr passed");
    endtask
    
    // Task to check fetch_low_isr (low priority interrupt vector)
    task check_fetch_low_isr();
        logic [ISIZ-1:0] fetch_addr;
        logic [1:0] fetch_sel;
        
        $display("Checking fetch_low_isr (low priority interrupt)");
        reset_dut();
        
        // Setup interrupt
        int_i = 2'b01; // Low priority interrupt
        inte_i = 2'b01; // Enable low priority
        
        // Load ISR vector (typically at address 0x18 for low priority)
        imem[24] = 16'h00FF;
        expected_pc = 24;
        
        // Wait for interrupt fetch - allow time for interrupt detection
        repeat (10) @(negedge clk_i);
        
        // Wait for interrupt fetch
        @(negedge clk_i);
        wait_for_fetch(fetch_addr, fetch_sel);
        
        if (fetch_addr !== 24) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: expected address 24, got %h", fetch_addr);
        end
        
        test_count++;
        $display("  fetch_low_isr passed");
    endtask
    
    // Task to check fetch_table_read (table read operation)
    task check_fetch_table_read();
        logic [ISIZ-1:0] fetch_addr;
        logic [1:0] fetch_sel;
        
        $display("Checking fetch_table_read (table read)");
        reset_dut();
        
        // Load a table read instruction
        imem[0] = 16'h0008; // Table read opcode
        expected_pc = 0;
        
        // Start fetch
        @(negedge clk_i);
        wait_for_fetch(fetch_addr, fetch_sel);
        
        if (fetch_addr !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: address mismatch");
        end
        
        // Check byte selects for table read (should be full word)
        if (fetch_sel !== 2'b11) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: byte selects mismatch");
        end
        
        test_count++;
        $display("  fetch_table_read passed");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 2**ISIZ; i++) begin
            imem[i] = 16'h0000;
        end
        
        // Run tests
        check_fetch_q3();
        check_fetch_q1();
        check_fetch_high_isr();
        check_fetch_low_isr();
        check_fetch_table_read();
        
        // All tests passed
        $display("PASS: [REQ_INSTRUCTION_FETCH]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Testbench timeout");
    end
    
endmodule
