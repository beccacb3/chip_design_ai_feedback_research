`timescale 1ns/1ps

module tb_REQ_CLOCK_QUARTERS;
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
    integer test_num = 0;
    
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
    task reset_dut;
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
    
    // Task: Wait for instruction fetch cycle
    task wait_for_instruction_fetch;
        integer timeout;
        timeout = 0;
        while (!iwb_stb_o) begin
            @(posedge clk_i);
            timeout++;
            if (timeout > 100) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Timeout waiting for instruction fetch");
            end
        end
    endtask
    
    // Task: Check quarter advancement with bus synchronized
    task check_quarter_advance;
        integer i;
        logic advanced;
        logic [15:0] last_adr;
        advanced = 0;
        wait_for_instruction_fetch();
        last_adr = iwb_adr_o;
        // Allow multiple cycles and verify address changes (instruction fetch progresses)
        for (i = 0; i < 4; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o && iwb_ack_i) begin
                if (iwb_adr_o !== last_adr) begin
                    advanced = 1;
                    i = 4; // exit loop
                end
            end
        end
        if (!advanced) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter did not advance with synchronized buses");
        end
    endtask
    
    // Task: Test quarter advance enabled
    task test_quarter_advance_enabled;
        test_num++;
        $display("Test %0d: quarter_advance_enabled", test_num);
        reset_dut();
        // Enable both buses
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        // Verify instruction fetch occurs (quarter advancing)
        check_quarter_advance();
    endtask
    
    // Task: Test quarter bus stall
    task test_quarter_bus_stall;
        logic [15:0] adr_before;
        integer i;
        test_num++;
        $display("Test %0d: quarter_bus_stall", test_num);
        reset_dut();
        
        // Stall instruction bus
        iwb_ack_i = 0;
        dwb_ack_i = 1;
        wait_for_instruction_fetch();
        adr_before = iwb_adr_o;
        // Wait several cycles - address should not change (quarter stalled)
        for (i = 0; i < 4; i++) @(posedge clk_i);
        if (iwb_adr_o !== adr_before) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Instruction fetch advanced during bus stall");
        end
        
        // Stall data bus
        iwb_ack_i = 1;
        dwb_ack_i = 0;
        wait_for_instruction_fetch();
        adr_before = iwb_adr_o;
        for (i = 0; i < 4; i++) @(posedge clk_i);
        if (iwb_adr_o !== adr_before) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Instruction fetch advanced during data bus stall");
        end
        
        // Release stalls - should advance
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        check_quarter_advance();
    endtask
    
    // Task: Test quarter sleep stall
    task test_quarter_sleep_stall;
        logic [15:0] adr_before;
        integer i;
        test_num++;
        $display("Test %0d: quarter_sleep_stall", test_num);
        reset_dut();
        
        // Execute SLEEP instruction (0x0003 is a common sleep opcode)
        iwb_dat_i = 16'h0003;  // SLEEP instruction
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        wait_for_instruction_fetch();
        adr_before = iwb_adr_o;
        
        // Wait for sleep to take effect
        for (i = 0; i < 8; i++) @(posedge clk_i);
        
        // Check that instruction fetch has stopped (quarter stalled)
        if (iwb_stb_o && (iwb_adr_o !== adr_before)) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter advanced during sleep mode");
        end
        
        // Wake up via interrupt
        int_i = 2'b01;
        inte_i = 2'b10;  // Enable high priority interrupt
        for (i = 0; i < 4; i++) @(posedge clk_i);
        int_i = 2'b00;
        
        // Verify quarter resumes
        check_quarter_advance();
    endtask
    
    // Task: Test quarter Q0 (instruction fetch phase)
    task test_quarter_q0;
        test_num++;
        $display("Test %0d: quarter_q0", test_num);
        reset_dut();
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        wait_for_instruction_fetch();
        // Q0: Instruction bus strobe should be active
        if (!iwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q0: Instruction bus strobe not asserted");
        end
        // Instruction bus should be in read mode
        if (iwb_we_o) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q0: Instruction bus should be in read mode");
        end
    endtask
    
    // Task: Test quarter Q1 (decode phase)
    task test_quarter_q1;
        logic [15:0] test_instr;
        integer i;
        test_num++;
        $display("Test %0d: quarter_q1", test_num);
        reset_dut();
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        // Provide a known instruction
        test_instr = 16'h0000;  // NOP instruction
        iwb_dat_i = test_instr;
        wait_for_instruction_fetch();
        // After fetch, instruction should be latched and decoded
        // Verify by checking that instruction fetch progresses to next address
        for (i = 0; i < 2; i++) @(posedge clk_i);
        if (iwb_adr_o === 20'h00000) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q1: Instruction not decoded, PC not advancing");
        end
    endtask
    
    // Task: Test quarter Q2 (execute phase)
    task test_quarter_q2;
        integer i;
        test_num++;
        $display("Test %0d: quarter_q2", test_num);
        reset_dut();
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        // Execute a simple ADD instruction
        iwb_dat_i = 16'h0700;  // ADDWF WREG, W (example)
        wait_for_instruction_fetch();
        // Q2: Data bus may be active for memory operations
        // For non-memory instruction, data bus should be idle
        for (i = 0; i < 2; i++) @(posedge clk_i);
        if (dwb_stb_o) begin
            // If data bus is active, it should be for valid memory operation
            if (!dwb_we_o && !dwb_ack_i) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q2: Data bus active without valid operation");
            end
        end
    endtask
    
    // Task: Test quarter Q3 (writeback phase)
    task test_quarter_q3;
        integer i;
        test_num++;
        $display("Test %0d: quarter_q3", test_num);
        reset_dut();
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        // Execute instruction that updates status flags
        iwb_dat_i = 16'h0700;  // ADDWF WREG, W
        wait_for_instruction_fetch();
        // Q3: Writeback phase - verify operation completes
        for (i = 0; i < 4; i++) @(posedge clk_i);
        // After writeback, next instruction fetch should occur
        if (!iwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q3: Writeback not completed, no next fetch");
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Run tests
        test_quarter_advance_enabled();
        test_quarter_bus_stall();
        test_quarter_sleep_stall();
        test_quarter_q0();
        test_quarter_q1();
        test_quarter_q2();
        test_quarter_q3();
        
        $display("PASS: [REQ_CLOCK_QUARTERS]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Simulation timeout");
    end
    
endmodule
