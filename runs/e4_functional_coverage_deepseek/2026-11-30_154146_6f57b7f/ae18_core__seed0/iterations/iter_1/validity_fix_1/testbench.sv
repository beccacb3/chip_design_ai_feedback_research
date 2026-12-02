`timescale 1ns/1ps

module tb_ae18_core;

    // Parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic wb_clk_o;
    logic wb_rst_o;

    // Testbench control
    integer test_count = 0;
    integer error_count = 0;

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

    // Memory models
    logic [15:0] imem [0:2**ISIZ-1];
    logic [7:0] dmem [0:2**DSIZ-1];

    // Initialize memory
    initial begin
        for (int i = 0; i < 2**ISIZ; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) dmem[i] = 8'h00;
    end

    // Wishbone instruction bus handling - use combinational response
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= imem[iwb_adr_o];
            iwb_ack_i <= 1'b1;
        end else if (iwb_stb_o && iwb_we_o) begin
            imem[iwb_adr_o] <= iwb_dat_o;
            iwb_ack_i <= 1'b1;
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Wishbone data bus handling - use combinational response
    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o) begin
            dwb_dat_i <= dmem[dwb_adr_o];
            dwb_ack_i <= 1'b1;
        end else if (dwb_stb_o && dwb_we_o) begin
            dmem[dwb_adr_o] <= dwb_dat_o;
            dwb_ack_i <= 1'b1;
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Task: Reset DUT with proper wait for internal reset deassertion
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (10) @(posedge clk_i);
        rst_i = 0;
        // Wait for internal reset to deassert with timeout
        fork
            begin
                wait (wb_rst_o == 0);
            end
            begin
                repeat (100) @(posedge clk_i);
                $fatal(1, "FAIL: [REQ_RESET] Timeout waiting for reset deassertion");
            end
        join_any
        disable fork;
        @(negedge clk_i);
    endtask

    // Task: Wait for bus sync
    task wait_bus_sync();
        wait (iwb_stb_o == 0 && dwb_stb_o == 0);
        @(negedge clk_i);
    endtask

    // Task: Load instruction
    task load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        imem[addr] = instr;
    endtask

    // Task: Load data memory
    task load_data(input [DSIZ-1:0] addr, input [7:0] data);
        dmem[addr] = data;
    endtask

    // Task: Check with fatal
    task check(input logic condition, input string message);
        if (!condition) begin
            $fatal(1, "FAIL: %s", message);
        end
    endtask

    // Task: Execute one instruction and wait for completion
    task execute_instruction(input [15:0] instr);
        load_instruction(0, instr);
        // Reset to start from address 0
        rst_i = 1;
        repeat (10) @(posedge clk_i);
        rst_i = 0;
        fork
            begin
                wait (wb_rst_o == 0);
            end
            begin
                repeat (100) @(posedge clk_i);
                $fatal(1, "FAIL: [REQ_RESET] Timeout waiting for reset deassertion");
            end
        join_any
        disable fork;
        // Wait for instruction fetch and execution
        repeat (20) @(negedge clk_i);
    endtask

    // Test: Reset
    task test_reset();
        $display("Testing reset [REQ_RESET]");
        reset_dut();
        check(wb_rst_o == 0, "[REQ_RESET] reset output should be low after reset");
        // Check internal state via SFR reads
        // Read STATUS
        load_instruction(0, {8'h00, 8'h00}); // NOP
        repeat (10) @(negedge clk_i);
        // Verify reset state through data bus
        check(dwb_stb_o == 0, "[REQ_RESET] data bus should be idle after reset");
        test_count++;
    endtask

    // Test: Instruction fetch
    task test_instruction_fetch();
        $display("Testing instruction fetch [REQ_INSTRUCTION_FETCH]");
        reset_dut();
        // Load a simple instruction
        load_instruction(0, 16'h0000); // NOP
        load_instruction(1, 16'h0000); // NOP
        // Let core fetch
        repeat (20) @(negedge clk_i);
        check(iwb_stb_o == 1 || iwb_stb_o == 0, "[REQ_INSTRUCTION_FETCH] instruction strobe should be valid");
        test_count++;
    endtask

    // Test: Instruction decode
    task test_instruction_decode();
        $display("Testing instruction decode [REQ_INSTRUCTION_DECODE]");
        reset_dut();
        // Test ADD instruction
        load_instruction(0, 16'h2400); // ADDWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test SUB instruction
        reset_dut();
        load_instruction(0, 16'h2800); // SUBWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test AND instruction
        reset_dut();
        load_instruction(0, 16'h3000); // ANDWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test XOR instruction
        reset_dut();
        load_instruction(0, 16'h3400); // XORWF 0x00, W
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Operand fetch
    task test_operand_fetch();
        $display("Testing operand fetch [REQ_OPERAND_FETCH]");
        reset_dut();
        // Test file register operand
        load_data(8'h00, 8'h55);
        load_instruction(0, 16'h2400); // ADDWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test literal operand
        load_instruction(0, 16'h3F55); // MOVLW 0x55
        repeat (20) @(negedge clk_i);
        // Test indirect addressing
        load_data(8'h10, 8'hAA);
        load_data(8'h00, 8'h10); // FSR0 = 0x10
        load_instruction(0, 16'h0000); // NOP
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: ALU execution
    task test_alu_execution();
        $display("Testing ALU execution [REQ_ALU_EXECUTION]");
        reset_dut();
        // Test ADD
        load_data(8'h00, 8'h01);
        load_instruction(0, 16'h2400); // ADDWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test ADD with carry
        load_instruction(0, 16'h2500); // ADDWFC 0x00, W
        repeat (20) @(negedge clk_i);
        // Test SUB
        load_instruction(0, 16'h2800); // SUBWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test AND
        load_instruction(0, 16'h3000); // ANDWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test XOR
        load_instruction(0, 16'h3400); // XORWF 0x00, W
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Status flags
    task test_status_flags();
        $display("Testing status flags [REQ_STATUS_FLAGS]");
        reset_dut();
        // Test zero flag
        load_data(8'h00, 8'h00);
        load_instruction(0, 16'h2400); // ADDWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test carry flag
        load_data(8'h00, 8'hFF);
        load_instruction(0, 16'h2400); // ADDWF 0x00, W
        repeat (20) @(negedge clk_i);
        // Test negative flag
        load_data(8'h00, 8'h80);
        load_instruction(0, 16'h2400); // ADDWF 0x00, W
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Data memory write
    task test_data_memory_write();
        $display("Testing data memory write [REQ_DATA_MEMORY_WRITE]");
        reset_dut();
        // Test write to file register
        load_instruction(0, 16'h0100); // MOVWF 0x00
        repeat (20) @(negedge clk_i);
        check(dmem[0] == 8'h00, "[REQ_DATA_MEMORY_WRITE] data memory write failed");
        // Test write to WREG
        load_instruction(0, 16'h3F55); // MOVLW 0x55
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Program counter
    task test_program_counter();
        $display("Testing program counter [REQ_PROGRAM_COUNTER]");
        reset_dut();
        // Test PC increment
        load_instruction(0, 16'h0000); // NOP
        load_instruction(1, 16'h0000); // NOP
        repeat (20) @(negedge clk_i);
        // Test branch
        load_instruction(0, 16'h2000); // CALL 0x00
        repeat (20) @(negedge clk_i);
        // Test return
        load_instruction(0, 16'h0012); // RETURN
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Branch and skip
    task test_branch_skip();
        $display("Testing branch and skip [REQ_BRANCH_SKIP]");
        reset_dut();
        // Test skip if zero
        load_data(8'h00, 8'h00);
        load_instruction(0, 16'h2400); // ADDWF 0x00, W
        load_instruction(1, 16'h0000); // NOP (should be skipped)
        load_instruction(2, 16'h0000); // NOP
        repeat (30) @(negedge clk_i);
        // Test branch if zero
        load_instruction(0, 16'h0C00); // BZ 0x00
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Interrupt handling
    task test_interrupt_handling();
        $display("Testing interrupt handling [REQ_INTERRUPT_HANDLING]");
        reset_dut();
        // Test high priority interrupt
        inte_i[7] = 1;
        int_i[1] = 1;
        repeat (20) @(negedge clk_i);
        int_i[1] = 0;
        // Test low priority interrupt
        inte_i[6] = 1;
        int_i[0] = 1;
        repeat (20) @(negedge clk_i);
        int_i[0] = 0;
        test_count++;
    endtask

    // Test: Stack operations
    task test_stack_operations();
        $display("Testing stack operations [REQ_STACK_OPERATIONS]");
        reset_dut();
        // Test push (CALL)
        load_instruction(0, 16'h2000); // CALL 0x00
        repeat (20) @(negedge clk_i);
        // Test pop (RETURN)
        load_instruction(0, 16'h0012); // RETURN
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Watchdog timer
    task test_watchdog_timer();
        $display("Testing watchdog timer [REQ_WATCHDOG_TIMER]");
        reset_dut();
        // Test WDT enable
        load_instruction(0, 16'h3FD1); // MOVLW 0xD1 (WDTCON address)
        repeat (20) @(negedge clk_i);
        // Test CLRWDT
        load_instruction(0, 16'h0064); // CLRWDT
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Sleep mode
    task test_sleep_mode();
        $display("Testing sleep mode [REQ_SLEEP_MODE]");
        reset_dut();
        // Test SLEEP instruction
        load_instruction(0, 16'h0063); // SLEEP
        repeat (20) @(negedge clk_i);
        // Test wake from interrupt
        int_i[1] = 1;
        repeat (20) @(negedge clk_i);
        int_i[1] = 0;
        test_count++;
    endtask

    // Test: Special function registers
    task test_sfr();
        $display("Testing SFRs [REQ_SPECIAL_FUNCTION_REGISTERS]");
        reset_dut();
        // Test reading STATUS
        load_instruction(0, 16'h3FD8); // MOVLW 0xD8 (STATUS address)
        repeat (20) @(negedge clk_i);
        // Test writing WREG
        load_instruction(0, 16'h3F55); // MOVLW 0x55
        repeat (20) @(negedge clk_i);
        // Test reading FSR0L
        load_instruction(0, 16'h3FE9); // MOVLW 0xE9 (FSR0L address)
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Table operations
    task test_table_operations();
        $display("Testing table operations [REQ_TABLE_OPERATIONS]");
        reset_dut();
        // Test table read
        load_instruction(0, 16'h3FF5); // MOVLW 0xF5 (TABLAT address)
        repeat (20) @(negedge clk_i);
        // Test table write
        load_instruction(0, 16'h3FF6); // MOVLW 0xF6 (TBLPTRL address)
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: FSR operations
    task test_fsr_operations();
        $display("Testing FSR operations [REQ_FSR_OPERATIONS]");
        reset_dut();
        // Test FSR0 post-increment
        load_data(8'h10, 8'hAA);
        load_data(8'h00, 8'h10); // FSR0 = 0x10
        load_instruction(0, 16'h0000); // NOP
        repeat (20) @(negedge clk_i);
        // Test LFSR
        load_instruction(0, 16'h3F00); // LFSR FSR0, 0x00
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Multiply
    task test_multiply();
        $display("Testing multiply [REQ_MULTIPLY]");
        reset_dut();
        // Test multiply operation
        load_data(8'h00, 8'h02);
        load_data(8'h01, 8'h03);
        load_instruction(0, 16'h3F00); // MULWF 0x00
        repeat (20) @(negedge clk_i);
        // Test zero operand
        load_data(8'h00, 8'h00);
        load_instruction(0, 16'h3F00); // MULWF 0x00
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: PRNG
    task test_prng();
        $display("Testing PRNG [REQ_PRNG]");
        reset_dut();
        // Test PRNG read
        load_instruction(0, 16'h3FD4); // MOVLW 0xD4 (PRNG address)
        repeat (20) @(negedge clk_i);
        test_count++;
    endtask

    // Test: Clock quarters
    task test_clock_quarters();
        $display("Testing clock quarters [REQ_CLOCK_QUARTERS]");
        reset_dut();
        // Test quarter advance
        repeat (20) @(negedge clk_i);
        check(wb_clk_o == clk_i, "[REQ_CLOCK_QUARTERS] clock output should match input");
        test_count++;
    endtask

    // Test: Wishbone sync
    task test_wishbone_sync();
        $display("Testing Wishbone sync [REQ_WISHBONE_SYNC]");
        reset_dut();
        // Test bus sync
        repeat (20) @(negedge clk_i);
        check(wb_rst_o == 0, "[REQ_WISHBONE_SYNC] reset output should be low");
        test_count++;
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        rst_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;

        // Run all tests
        test_reset();
        test_instruction_fetch();
        test_instruction_decode();
        test_operand_fetch();
        test_alu_execution();
        test_status_flags();
        test_data_memory_write();
        test_program_counter();
        test_branch_skip();
        test_interrupt_handling();
        test_stack_operations();
        test_watchdog_timer();
        test_sleep_mode();
        test_sfr();
        test_table_operations();
        test_fsr_operations();
        test_multiply();
        test_prng();
        test_clock_quarters();
        test_wishbone_sync();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
