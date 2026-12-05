`timescale 1ns/1ps

module tb_REQ_SLEEP_MODE;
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
    logic [15:0] expected_pc;
    logic [2:0] expected_fsm;
    logic [15:0] expected_wreg;
    logic [7:0] expected_wdt;
    logic [7:0] expected_status;
    logic [7:0] expected_bsr;
    logic [7:0] expected_fsr0l, expected_fsr0h;
    logic [7:0] expected_fsr1l, expected_fsr1h;
    logic [7:0] expected_fsr2l, expected_fsr2h;
    logic [7:0] expected_prodl, expected_prodh;
    logic [7:0] expected_tablat;
    logic [7:0] expected_tblptrl, expected_tblptrh, expected_tblptru;
    logic [7:0] expected_pclath, expected_pclatu;
    logic [7:0] expected_stkptr;
    logic [7:0] expected_tosl, expected_tosh, expected_tosu;
    logic [7:0] expected_prng;
    
    // Instruction opcodes - derived from RTL decode logic
    // SLEEP: opcode 0000 0000 0000 0011 (bits 15-0)
    localparam OP_SLEEP = 16'h0003;
    localparam OP_NOP = 16'h0000;
    localparam OP_MOVWF = 16'h0080;
    localparam OP_MOVLW = 16'h0E00;
    localparam OP_BSF = 16'h1400;
    localparam OP_BCF = 16'h1000;
    localparam OP_GOTO = 16'h2FFF;
    localparam OP_CALL = 16'h2000;
    localparam OP_RETURN = 16'h0012;
    localparam OP_RETFIE = 16'h0013;
    localparam OP_CLRWDT = 16'h0004;
    
    // FSM states
    localparam FSM_RUN = 3'h0;
    localparam FSM_ISRL = 3'h1;
    localparam FSM_ISRH = 3'h2;
    localparam FSM_SLEEP = 3'h3;
    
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
    initial begin
        for (int i = 0; i < 256; i++) begin
            instr_mem[i] = 16'h0000;
        end
        for (int i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
    end
    
    // Instruction memory read with proper timing
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= instr_mem[iwb_adr_o[7:0]];
            iwb_ack_i <= 1'b1;
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end
    
    // Data memory read/write with proper timing
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_ack_i <= 1'b1;
            end else begin
                dwb_dat_i <= data_mem[dwb_adr_o];
                dwb_ack_i <= 1'b1;
            end
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end
    
    // Reset task
    task reset_dut();
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        clk_i = 1'b0;
        #20;
        rst_i = 1'b0;
        #10;
    endtask
    
    // Wait for instruction fetch with timeout
    task wait_for_fetch();
        int timeout_count;
        timeout_count = 0;
        @(posedge clk_i);
        while (!iwb_stb_o) begin
            @(posedge clk_i);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Timeout waiting for instruction fetch");
            end
        end
        @(posedge clk_i);
    endtask
    
    // Check FSM state
    task check_fsm(input [2:0] expected, input string msg);
        if (dut.rFSM !== expected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s - FSM state mismatch: expected %0h, got %0h", msg, expected, dut.rFSM);
        end
    endtask
    
    // Check PC
    task check_pc(input [15:0] expected, input string msg);
        if ({dut.rPCU, dut.rPCH, dut.rPCL} !== expected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s - PC mismatch: expected %0h, got %0h", msg, expected, {dut.rPCU, dut.rPCH, dut.rPCL});
        end
    endtask
    
    // Check WDT cleared
    task check_wdt_cleared(input string msg);
        if (dut.rWDT !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s - WDT not cleared: got %0h", msg, dut.rWDT);
        end
    endtask
    
    // Check WDT not cleared
    task check_wdt_not_cleared(input string msg);
        if (dut.rWDT === 8'h00) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s - WDT unexpectedly cleared", msg);
        end
    endtask
    
    // Check interrupt flag
    task check_int_flag(input logic expected, input string msg);
        if (dut.rINTF !== expected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s - Interrupt flag mismatch: expected %0b, got %0b", msg, expected, dut.rINTF);
        end
    endtask
    
    // Test 1: sleep_entered - SLEEP instruction causes FSM to enter sleep state
    task test_sleep_entered();
        $display("Testing sleep_entered...");
        reset_dut();
        
        // Load SLEEP instruction at address 0
        instr_mem[0] = OP_SLEEP;
        
        // Execute reset sequence
        #20;
        
        // Wait for first instruction fetch
        wait_for_fetch();
        
        // Execute SLEEP instruction
        #20;
        
        // Check FSM is in sleep state
        check_fsm(FSM_SLEEP, "sleep_entered");
        
        // Check WDT cleared
        check_wdt_cleared("sleep_entered");
        
        // Check no more instruction fetches
        #20;
        if (iwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_entered - Core still fetching instructions in sleep mode");
        end
    endtask
    
    // Test 2: sleep_state - Core remains in sleep state until interrupt
    task test_sleep_state();
        $display("Testing sleep_state...");
        reset_dut();
        
        // Load SLEEP instruction
        instr_mem[0] = OP_SLEEP;
        
        #20;
        wait_for_fetch();
        #20;
        
        // Check FSM is in sleep state
        check_fsm(FSM_SLEEP, "sleep_state");
        
        // Wait several cycles
        #50;
        
        // Check still in sleep state
        check_fsm(FSM_SLEEP, "sleep_state - still sleeping");
        
        // Check no instruction fetches
        if (iwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_state - Core fetching instructions while in sleep");
        end
    endtask
    
    // Test 3: wake_from_sleep_high - High priority interrupt wakes core
    task test_wake_from_sleep_high();
        $display("Testing wake_from_sleep_high...");
        reset_dut();
        
        // Load SLEEP instruction at address 0
        instr_mem[0] = OP_SLEEP;
        // Load NOP at address 1 (should not execute before interrupt)
        instr_mem[1] = OP_NOP;
        // Load RETFIE at address 2 (interrupt handler)
        instr_mem[2] = OP_RETFIE;
        
        #20;
        wait_for_fetch();
        #20;
        
        // Check in sleep state
        check_fsm(FSM_SLEEP, "wake_from_sleep_high - entered sleep");
        
        // Assert high priority interrupt
        inte_i = 2'b10; // Enable high priority interrupt
        int_i = 2'b10;  // Assert high priority interrupt
        #20;
        
        // Check FSM transitions to ISRH
        check_fsm(FSM_ISRH, "wake_from_sleep_high - entered ISRH");
        
        // Check interrupt flag set
        check_int_flag(1'b1, "wake_from_sleep_high - interrupt flag");
        
        // Check PC points to interrupt vector (address 2)
        check_pc(16'h0002, "wake_from_sleep_high - PC after wake");
        
        // Execute RETFIE
        #40;
        
        // Check FSM back to RUN
        check_fsm(FSM_RUN, "wake_from_sleep_high - returned from ISR");
        
        // Check interrupt flag cleared
        check_int_flag(1'b0, "wake_from_sleep_high - interrupt flag cleared");
        
        // Deassert interrupt
        int_i = 2'b00;
        #20;
    endtask
    
    // Test 4: wake_from_sleep_low - Low priority interrupt wakes core
    task test_wake_from_sleep_low();
        $display("Testing wake_from_sleep_low...");
        reset_dut();
        
        // Load SLEEP instruction at address 0
        instr_mem[0] = OP_SLEEP;
        // Load NOP at address 1
        instr_mem[1] = OP_NOP;
        // Load RETFIE at address 2 (interrupt handler)
        instr_mem[2] = OP_RETFIE;
        
        #20;
        wait_for_fetch();
        #20;
        
        // Check in sleep state
        check_fsm(FSM_SLEEP, "wake_from_sleep_low - entered sleep");
        
        // Assert low priority interrupt
        inte_i = 2'b01; // Enable low priority interrupt
        int_i = 2'b01;  // Assert low priority interrupt
        #20;
        
        // Check FSM transitions to ISRL
        check_fsm(FSM_ISRL, "wake_from_sleep_low - entered ISRL");
        
        // Check interrupt flag set
        check_int_flag(1'b1, "wake_from_sleep_low - interrupt flag");
        
        // Check PC points to interrupt vector (address 2)
        check_pc(16'h0002, "wake_from_sleep_low - PC after wake");
        
        // Execute RETFIE
        #40;
        
        // Check FSM back to RUN
        check_fsm(FSM_RUN, "wake_from_sleep_low - returned from ISR");
        
        // Check interrupt flag cleared
        check_int_flag(1'b0, "wake_from_sleep_low - interrupt flag cleared");
        
        // Deassert interrupt
        int_i = 2'b00;
        #20;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk_i = 1'b0;
        rst_i = 1'b1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Run tests
        test_sleep_entered();
        test_sleep_state();
        test_wake_from_sleep_high();
        test_wake_from_sleep_low();
        
        // All tests passed
        $display("PASS: [REQ_SLEEP_MODE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Testbench timeout");
    end
    
endmodule
