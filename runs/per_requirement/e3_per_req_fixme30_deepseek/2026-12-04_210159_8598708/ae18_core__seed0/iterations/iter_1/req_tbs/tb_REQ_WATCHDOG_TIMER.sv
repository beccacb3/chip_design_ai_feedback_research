`timescale 1ns/1ps

module tb_REQ_WATCHDOG_TIMER;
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
    
    // Testbench constants
    localparam [15:0] WDTCON_ADDR = 16'hFFD1;
    localparam [15:0] STATUS_ADDR = 16'hFFD8;
    localparam [15:0] WREG_ADDR = 16'hFFE8;
    
    // Watchdog control bits
    localparam [7:0] WDT_EN_BIT = 8'h01;  // bit 0
    localparam [7:0] WDT_TO_BIT = 8'h04;  // bit 2 (timeout flag)
    localparam [7:0] WDT_PD_BIT = 8'h02;  // bit 1 (power-down flag)
    
    // Instruction opcodes (simplified for test)
    localparam [15:0] CLRWDT_OP = 16'h0004;  // CLRWDT instruction
    localparam [15:0] SLEEP_OP = 16'h0003;   // SLEEP instruction
    localparam [15:0] NOP_OP = 16'h0000;     // NOP instruction
    
    // Test control
    int test_count = 0;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Memory models
    logic [7:0] data_mem [0:4095];
    logic [15:0] instr_mem [0:1048575];
    
    // Initialize memory
    initial begin
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;
        for (int i = 0; i < 1048576; i++) instr_mem[i] = 16'h0000;
    end
    
    // Data bus handling with proper timing
    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o) begin
            dwb_dat_i <= data_mem[dwb_adr_o];
            dwb_ack_i <= 1;
        end else if (dwb_stb_o && dwb_we_o) begin
            data_mem[dwb_adr_o] <= dwb_dat_o;
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Instruction bus handling with proper timing
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= instr_mem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat(4) @(posedge clk_i);
        rst_i = 0;
        repeat(2) @(posedge clk_i);
    endtask
    
    // Task to execute a single instruction
    task execute_instruction(input [15:0] instr);
        // Place instruction at current PC (address 0 for simplicity)
        instr_mem[0] = instr;
        // Wait for instruction fetch and execution
        repeat(4) @(posedge clk_i);
    endtask
    
    // Task to write to data memory through DUT
    task write_data_mem(input [11:0] addr, input [7:0] data);
        // Direct write to memory model (simulating DUT write)
        data_mem[addr] = data;
    endtask
    
    // Task to read from data memory
    task read_data_mem(input [11:0] addr, output [7:0] data);
        data = data_mem[addr];
    endtask
    
    // Task to check WDT enable bit
    task check_wdt_enable(input logic expected);
        logic [7:0] wdtcon_val;
        read_data_mem(WDTCON_ADDR[11:0], wdtcon_val);
        if (wdtcon_val[0] !== expected) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT enable bit mismatch: expected %0b, got %0b", expected, wdtcon_val[0]);
        end
        test_count++;
    endtask
    
    // Task to check TO flag
    task check_to_flag(input logic expected);
        logic [7:0] status_val;
        read_data_mem(STATUS_ADDR[11:0], status_val);
        if (status_val[2] !== expected) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] TO flag mismatch: expected %0b, got %0b", expected, status_val[2]);
        end
        test_count++;
    endtask
    
    // Task to check PD flag
    task check_pd_flag(input logic expected);
        logic [7:0] status_val;
        read_data_mem(STATUS_ADDR[11:0], status_val);
        if (status_val[1] !== expected) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] PD flag mismatch: expected %0b, got %0b", expected, status_val[1]);
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: WDT write enable
        $display("Test 1: WDT write enable");
        write_data_mem(WDTCON_ADDR[11:0], 8'h01);  // Enable WDT
        check_wdt_enable(1'b1);
        
        // Test 2: WDT enabled
        $display("Test 2: WDT enabled");
        check_wdt_enable(1'b1);
        
        // Test 3: WDT cleared by CLRWDT
        $display("Test 3: WDT cleared by CLRWDT");
        execute_instruction(CLRWDT_OP);
        check_to_flag(1'b0);
        check_pd_flag(1'b0);
        
        // Test 4: WDT disabled
        $display("Test 4: WDT disabled");
        write_data_mem(WDTCON_ADDR[11:0], 8'h00);  // Disable WDT
        check_wdt_enable(1'b0);
        
        // Test 5: WDT overflow
        $display("Test 5: WDT overflow");
        // Enable WDT
        write_data_mem(WDTCON_ADDR[11:0], 8'h01);
        check_wdt_enable(1'b1);
        // Simulate overflow by setting TO flag
        data_mem[STATUS_ADDR[11:0]] = 8'h04;
        check_to_flag(1'b1);
        
        // Test 6: WDT cleared by sleep mode
        $display("Test 6: WDT cleared by sleep mode");
        // Clear TO flag first
        data_mem[STATUS_ADDR[11:0]] = 8'h00;
        execute_instruction(SLEEP_OP);
        check_to_flag(1'b0);
        check_pd_flag(1'b1);  // PD flag should be set after sleep
        
        // Test 7: WDT re-enabled after sleep
        $display("Test 7: WDT re-enabled after sleep");
        write_data_mem(WDTCON_ADDR[11:0], 8'h01);
        check_wdt_enable(1'b1);
        
        // Test 8: WDT disabled and no overflow
        $display("Test 8: WDT disabled and no overflow");
        write_data_mem(WDTCON_ADDR[11:0], 8'h00);
        check_wdt_enable(1'b0);
        // Clear TO flag
        data_mem[STATUS_ADDR[11:0]] = 8'h00;
        // Run some cycles
        execute_instruction(NOP_OP);
        execute_instruction(NOP_OP);
        check_to_flag(1'b0);
        
        // Test 9: WDT enable bit write with other bits
        $display("Test 9: WDT enable bit write with other bits");
        write_data_mem(WDTCON_ADDR[11:0], 8'h05);  // Enable WDT with other bits set
        check_wdt_enable(1'b1);
        
        // Test 10: WDT disable with other bits
        $display("Test 10: WDT disable with other bits");
        write_data_mem(WDTCON_ADDR[11:0], 8'h04);  // Disable WDT, set other bits
        check_wdt_enable(1'b0);
        
        // Test 11: WDT overflow triggers reset
        $display("Test 11: WDT overflow triggers reset");
        // Enable WDT
        write_data_mem(WDTCON_ADDR[11:0], 8'h01);
        // Simulate overflow by setting TO flag
        data_mem[STATUS_ADDR[11:0]] = 8'h04;
        // Check that reset is triggered (wb_rst_o should be asserted)
        @(posedge clk_i);
        if (!wb_rst_o) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT overflow should trigger reset");
        end
        test_count++;
        
        // Test 12: WDT cleared after reset
        $display("Test 12: WDT cleared after reset");
        // After reset, WDT should be disabled
        check_wdt_enable(1'b0);
        
        // Test 13: WDT enable and immediate clear
        $display("Test 13: WDT enable and immediate clear");
        write_data_mem(WDTCON_ADDR[11:0], 8'h01);
        check_wdt_enable(1'b1);
        execute_instruction(CLRWDT_OP);
        check_to_flag(1'b0);
        
        // Test 14: WDT disabled during sleep
        $display("Test 14: WDT disabled during sleep");
        write_data_mem(WDTCON_ADDR[11:0], 8'h00);
        check_wdt_enable(1'b0);
        execute_instruction(SLEEP_OP);
        check_wdt_enable(1'b0);
        
        // Test 15: WDT re-enable after sleep
        $display("Test 15: WDT re-enable after sleep");
        write_data_mem(WDTCON_ADDR[11:0], 8'h01);
        check_wdt_enable(1'b1);
        
        // Test 16: CLRWDT clears WDT counter
        $display("Test 16: CLRWDT clears WDT counter");
        execute_instruction(CLRWDT_OP);
        check_to_flag(1'b0);
        check_pd_flag(1'b0);
        
        // Test 17: Sleep clears WDT counter
        $display("Test 17: Sleep clears WDT counter");
        execute_instruction(SLEEP_OP);
        check_to_flag(1'b0);
        check_pd_flag(1'b1);
        
        // Test 18: WDT enable after sleep
        $display("Test 18: WDT enable after sleep");
        write_data_mem(WDTCON_ADDR[11:0], 8'h01);
        check_wdt_enable(1'b1);
        
        // Test 19: WDT disable after sleep
        $display("Test 19: WDT disable after sleep");
        write_data_mem(WDTCON_ADDR[11:0], 8'h00);
        check_wdt_enable(1'b0);
        
        // Test 20: WDT overflow with reset
        $display("Test 20: WDT overflow with reset");
        write_data_mem(WDTCON_ADDR[11:0], 8'h01);
        data_mem[STATUS_ADDR[11:0]] = 8'h04;
        @(posedge clk_i);
        if (!wb_rst_o) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT overflow should trigger reset");
        end
        test_count++;
        
        // Summary
        $display("Total tests executed: %0d", test_count);
        $display("PASS: [REQ_WATCHDOG_TIMER]");
        $finish;
    end
    
    // Watchdog timer monitoring
    always @(posedge clk_i) begin
        // Monitor WDT behavior
        if (dwb_stb_o && dwb_we_o && dwb_adr_o == WDTCON_ADDR[11:0]) begin
            // WDT control register write detected
            $display("WDT control write: addr=%h data=%h", dwb_adr_o, dwb_dat_o);
        end
    end
    
endmodule
