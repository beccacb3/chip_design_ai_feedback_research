`timescale 1ns/1ps

module tb_REQ_WATCHDOG_TIMER;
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
    static integer test_count = 0;
    
    // Instruction memory model
    logic [15:0] instr_mem [0:255];
    static integer instr_count = 0;
    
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
    
    // Instruction memory model - respond to fetch requests
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            // Instruction fetch
            if (iwb_adr_o < 256) begin
                iwb_dat_i = instr_mem[iwb_adr_o];
                iwb_ack_i = 1;
            end else begin
                iwb_dat_i = 16'h0000; // NOP
                iwb_ack_i = 1;
            end
        end else begin
            iwb_ack_i = 0;
        end
    end
    
    // Data memory model
    logic [7:0] data_mem [0:4095];
    
    // Initialize data memory
    initial begin
        for (int i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
    end
    
    // Data bus response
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
    
    // Task: Reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        @(negedge clk_i);
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
        @(negedge clk_i);
    endtask
    
    // Task: Load instruction sequence
    task load_program(input [15:0] instrs[], input int count);
        for (int i = 0; i < count; i++) begin
            instr_mem[i] = instrs[i];
        end
        instr_count = count;
    endtask
    
    // Task: Execute program and wait for completion
    task execute_program(input int cycles);
        int cycle_count = 0;
        while (cycle_count < cycles) begin
            @(posedge clk_i);
            cycle_count++;
        end
    endtask
    
    // Task: Write to WDTCON register using MOVWF instruction
    // MOVWF uses opcode 0x0085 with file address in lower 8 bits
    task write_wdtcon(input [7:0] value);
        logic [15:0] program[2];
        // MOVWF WDTCON - opcode 0x0085, address 0xD1
        program[0] = 16'h0085 | 16'h00D1;
        // NOP to allow write to complete
        program[1] = 16'h0000;
        load_program(program, 2);
        execute_program(10);
        // Verify write occurred
        if (data_mem[12'hFFD1] !== value) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDTCON write failed. Expected %h, got %h", value, data_mem[12'hFFD1]);
        end
    endtask
    
    // Task: Execute CLRWDT instruction
    task execute_clrwdt();
        logic [15:0] program[2];
        // CLRWDT - opcode 0x0004
        program[0] = 16'h0004;
        program[1] = 16'h0000; // NOP
        load_program(program, 2);
        execute_program(10);
    endtask
    
    // Task: Execute SLEEP instruction
    task execute_sleep();
        logic [15:0] program[2];
        // SLEEP - opcode 0x0003
        program[0] = 16'h0003;
        program[1] = 16'h0000; // NOP
        load_program(program, 2);
        execute_program(10);
    endtask
    
    // Task: Check watchdog reset occurred
    task check_wdt_reset();
        int timeout = 0;
        while (wb_rst_o !== 1 && timeout < 1000) begin
            @(posedge clk_i);
            timeout++;
        end
        if (wb_rst_o !== 1) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog reset not asserted within timeout");
        end
        // Wait for reset to deassert
        timeout = 0;
        while (wb_rst_o !== 0 && timeout < 100) begin
            @(posedge clk_i);
            timeout++;
        end
    endtask
    
    // Test 1: wdt_cleared - CLRWDT clears the timer
    task test_wdt_cleared();
        $display("Test: wdt_cleared");
        reset_dut();
        
        // Enable watchdog
        write_wdtcon(8'h01);
        
        // Execute CLRWDT
        execute_clrwdt();
        
        // Verify no reset occurs (timer was cleared)
        execute_program(20);
        if (wb_rst_o !== 0) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Reset asserted after CLRWDT");
        end
        test_count++;
    endtask
    
    // Test 2: wdt_enabled - Watchdog timer increments when enabled
    task test_wdt_enabled();
        $display("Test: wdt_enabled");
        reset_dut();
        
        // Enable watchdog
        write_wdtcon(8'h01);
        
        // Verify timer is running (no immediate reset, but timer active)
        execute_program(10);
        if (wb_rst_o !== 0) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Unexpected reset while WDT enabled");
        end
        test_count++;
    endtask
    
    // Test 3: wdt_disabled - Watchdog timer does not increment when disabled
    task test_wdt_disabled();
        $display("Test: wdt_disabled");
        reset_dut();
        
        // Disable watchdog (default state)
        write_wdtcon(8'h00);
        
        // Run for extended period - no reset should occur
        execute_program(50);
        if (wb_rst_o !== 0) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Reset asserted while WDT disabled");
        end
        test_count++;
    endtask
    
    // Test 4: wdt_overflow - Watchdog timer overflow triggers reset
    task test_wdt_overflow();
        $display("Test: wdt_overflow");
        reset_dut();
        
        // Enable watchdog
        write_wdtcon(8'h01);
        
        // Wait for overflow (timer should overflow after some time)
        check_wdt_reset();
        
        test_count++;
    endtask
    
    // Test 5: wdt_write_enable - WDTCON register can be written
    task test_wdt_write_enable();
        $display("Test: wdt_write_enable");
        reset_dut();
        
        // Write to WDTCON to enable
        write_wdtcon(8'h01);
        
        // Write to WDTCON to disable
        write_wdtcon(8'h00);
        
        // Verify no reset occurs when disabled
        execute_program(20);
        if (wb_rst_o !== 0) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Reset asserted after disabling WDT");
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
        
        // Run tests
        test_wdt_cleared();
        test_wdt_enabled();
        test_wdt_disabled();
        test_wdt_overflow();
        test_wdt_write_enable();
        
        // Report results
        $display("PASS: [REQ_WATCHDOG_TIMER]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Testbench timeout");
    end

endmodule
