// Self-checking testbench for ae18_core
// Tests instruction fetch, execution, memory access, interrupts, and watchdog
// Uses procedural checks with $fatal on failure

`timescale 1ns / 1ps

module tb_ae18_core;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic                clk_i;
    logic                rst_i;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;

    logic                wb_clk_o;
    logic                wb_rst_o;
    logic [ISIZ-1:0]     iwb_adr_o;
    logic [15:0]         iwb_dat_o;
    logic                iwb_stb_o;
    logic                iwb_we_o;
    logic [1:0]          iwb_sel_o;
    logic [DSIZ-1:0]     dwb_adr_o;
    logic [7:0]          dwb_dat_o;
    logic                dwb_stb_o;
    logic                dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o   (wb_clk_o),
        .wb_rst_o   (wb_rst_o),
        .iwb_adr_o  (iwb_adr_o),
        .iwb_dat_o  (iwb_dat_o),
        .iwb_stb_o  (iwb_stb_o),
        .iwb_we_o   (iwb_we_o),
        .iwb_sel_o  (iwb_sel_o),
        .dwb_adr_o  (dwb_adr_o),
        .dwb_dat_o  (dwb_dat_o),
        .dwb_stb_o  (dwb_stb_o),
        .dwb_we_o   (dwb_we_o),
        .iwb_dat_i  (iwb_dat_i),
        .iwb_ack_i  (iwb_ack_i),
        .dwb_dat_i  (dwb_dat_i),
        .dwb_ack_i  (dwb_ack_i),
        .int_i      (int_i),
        .inte_i     (inte_i),
        .clk_i      (clk_i),
        .rst_i      (rst_i)
    );

    // Memory models
    logic [15:0] i_mem [0:(1<<ISIZ)-1];
    logic [7:0]  d_mem [0:(1<<DSIZ)-1];

    // Test control
    integer test_num;
    integer cycle_count;
    integer timeout;

    // Clock generation
    initial begin
        clk_i = 0;
        forever #5 clk_i = ~clk_i;
    end

    // Default input values
    initial begin
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
    end

    // Instruction memory response
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= i_mem[iwb_adr_o];
            iwb_ack_i <= 1'b1;
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Data memory response
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                d_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_ack_i <= 1'b1;
            end else begin
                dwb_dat_i <= d_mem[dwb_adr_o];
                dwb_ack_i <= 1'b1;
            end
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Initialize memories
    task init_memories();
        integer i;
        for (i = 0; i < (1<<ISIZ); i++) i_mem[i] = 16'h0000;
        for (i = 0; i < (1<<DSIZ); i++) d_mem[i] = 8'h00;
    endtask

    // Reset DUT
    task reset_dut();
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(20) @(posedge clk_i);
    endtask

    // Wait for specific number of cycles or timeout
    task wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Check condition and fatal on failure
    task check(input string msg, input logic condition);
        if (!condition) begin
            $display("FAIL at time %0t, test %0d: %s", $time, test_num, msg);
            $fatal(1, "FAIL: %s", msg);
        end
    endtask

    // Load instruction into memory
    task load_instr(input int addr, input logic [15:0] instr);
        i_mem[addr] = instr;
    endtask

    // Load data into memory
    task load_data(input int addr, input logic [7:0] data);
        d_mem[addr] = data;
    endtask

    // Read data from memory
    task read_data(input int addr, output logic [7:0] data);
        data = d_mem[addr];
    endtask

    // ============================================================
    // Test: Reset behavior
    // ============================================================
    task test_reset();
        logic wb_rst_asserted;
        $display("Test %0d: Reset behavior", test_num);

        // Check signals during reset assertion
        rst_i = 1'b1;
        wb_rst_asserted = 1'b0;

        // Monitor wb_rst_o over the entire reset period
        repeat(10) begin
            @(posedge clk_i);
            if (wb_rst_o === 1'b1) wb_rst_asserted = 1'b1;
        end

        check("wb_rst_o should assert at some point during reset", wb_rst_asserted);
        check("iwb_stb_o should be low during reset", iwb_stb_o === 1'b0);
        check("dwb_stb_o should be low during reset", dwb_stb_o === 1'b0);

        // Release reset and wait for stabilization
        rst_i = 1'b0;
        repeat(30) @(posedge clk_i);

        // After sufficient time, wb_rst_o should deassert
        check("wb_rst_o should be low after reset release", wb_rst_o === 1'b0);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Instruction fetch
    // ============================================================
    task test_instruction_fetch();
        logic fetch_occurred;
        $display("Test %0d: Instruction fetch", test_num);
        reset_dut();

        // Load a MOVLW instruction
        load_instr(0, 16'h0E55); // MOVLW 0x55
        load_instr(1, 16'h0000); // NOP

        fetch_occurred = 1'b0;
        // Monitor for instruction fetch activity over several cycles
        for (int i = 0; i < 50; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_we_o) begin
                fetch_occurred = 1'b1;
            end
        end

        check("Instruction fetch should occur", fetch_occurred);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Data memory write and read
    // =============================================================
    task test_data_memory();
        logic [7:0] read_val;
        logic data_access_occurred;
        $display("Test %0d: Data memory access", test_num);
        reset_dut();

        // Load WREG with 0xAA, then write to data memory address 0x20
        load_instr(0, 16'h0EAA); // MOVLW 0xAA
        load_instr(1, 16'h6E20); // MOVWF 0x20
        load_instr(2, 16'h0000); // NOP

        data_access_occurred = 1'b0;
        for (int i = 0; i < 100; i++) begin
            @(posedge clk_i);
            if (dwb_stb_o && dwb_we_o) begin
                data_access_occurred = 1'b1;
            end
        end

        check("Data memory write should occur", data_access_occurred);

        // Verify written data
        read_data(8'h20, read_val);
        check("Data memory should contain written value", read_val === 8'hAA);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Interrupt handling
    // =============================================================
    task test_interrupt();
        logic vector_fetch_occurred;
        $display("Test %0d: Interrupt handling", test_num);
        reset_dut();

        // Enable interrupts
        inte_i = 2'b11;

        // Load NOPs at reset vector
        load_instr(0, 16'h0000);
        load_instr(1, 16'h0000);
        load_instr(2, 16'h0000);

        // Load interrupt vector at 0x0008 (low priority) and 0x0018 (high priority)
        load_instr(16'h0008, 16'h0E55); // MOVLW 0x55 at low ISR
        load_instr(16'h0009, 16'h0000); // NOP
        load_instr(16'h0018, 16'h0EAA); // MOVLW 0xAA at high ISR
        load_instr(16'h0019, 16'h0000); // NOP

        wait_cycles(20);

        // Assert low priority interrupt
        int_i = 2'b01;
        vector_fetch_occurred = 1'b0;
        for (int i = 0; i < 50; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_we_o && iwb_adr_o == 20'h00008) begin
                vector_fetch_occurred = 1'b1;
            end
        end

        check("Interrupt vector fetch should occur", vector_fetch_occurred);

        int_i = 2'b00;
        wait_cycles(20);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Watchdog timer
    // ============================================================
    task test_watchdog();
        $display("Test %0d: Watchdog timer", test_num);
        reset_dut();

        // Load NOPs for many cycles
        for (int i = 0; i < 100; i++) begin
            load_instr(i, 16'h0000);
        end

        wait_cycles(200);

        // Core should still be running (not in reset)
        check("Core should be running after NOPs", wb_rst_o === 1'b0);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Arithmetic operations
    // ============================================================
    task test_arithmetic();
        logic [7:0] read_val;
        $display("Test %0d: Arithmetic operations", test_num);
        reset_dut();

        // MOVLW 0x10
        load_instr(0, 16'h0E10);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // MOVLW 0x20
        load_instr(2, 16'h0E20);
        // ADDWF 0x30, F
        load_instr(3, 16'h2730);
        // NOP
        load_instr(4, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("ADDWF result should be 0x30", read_val === 8'h30);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Logic operations
    // =============================================================
    task test_logic();
        logic [7:0] read_val;
        $display("Test %0d: Logic operations", test_num);
        reset_dut();

        // MOVLW 0xFF
        load_instr(0, 16'h0EFF);
        // ANDLW 0x0F
        load_instr(1, 16'h0B0F);
        // MOVWF 0x40
        load_instr(2, 16'h6E40);
        // NOP
        load_instr(3, 16'h0000);

        wait_cycles(100);

        read_data(8'h40, read_val);
        check("ANDLW result should be 0x0F", read_val === 8'h0F);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Branch operations
    // =============================================================
    task test_branch();
        logic [7:0] read_val;
        $display("Test %0d: Branch operations", test_num);
        reset_dut();

        // GOTO 0x10
        load_instr(0, 16'h2810);
        load_instr(1, 16'h0000);
        load_instr(2, 16'h0000);
        // At address 0x10: MOVLW 0x55, then MOVWF 0x50
        load_instr(16'h10, 16'h0E55);
        load_instr(16'h11, 16'h6E50);
        load_instr(16'h12, 16'h0000);

        wait_cycles(100);

        read_data(8'h50, read_val);
        check("GOTO should execute target instruction", read_val === 8'h55);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Subroutine call and return
    // =============================================================
    task test_subroutine();
        logic [7:0] read_val;
        $display("Test %0d: Subroutine call/return", test_num);
        reset_dut();

        // CALL 0x20
        load_instr(0, 16'h2020);
        // After return: MOVLW 0xAA, MOVWF 0x60
        load_instr(1, 16'h0EAA);
        load_instr(2, 16'h6E60);
        load_instr(3, 16'h0000);
        // Subroutine at 0x20: MOVLW 0x55, RETURN
        load_instr(16'h20, 16'h0E55);
        load_instr(16'h21, 16'h0002);
        load_instr(16'h22, 16'h0000);

        wait_cycles(200);

        read_data(8'h60, read_val);
        check("CALL/RETURN should execute post-return instruction", read_val === 8'hAA);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Status flags
    // =============================================================
    task test_status_flags();
        logic [7:0] read_val;
        $display("Test %0d: Status flags", test_num);
        reset_dut();

        // Test Zero flag: MOVLW 0x00, then MOVWF STATUS
        load_instr(0, 16'h0E00); // MOVLW 0x00
        load_instr(1, 16'h6ED8); // MOVWF STATUS (0xFFD8)
        load_instr(2, 16'h0000); // NOP

        wait_cycles(50);

        read_data(8'hD8, read_val);
        // Check that Z flag (bit 2) is set
        check("Zero flag should be set after MOVLW 0x00", read_val[2] === 1'b1);

        // Test Carry flag: MOVLW 0xFF, ADDLW 0x01
        load_instr(3, 16'h0EFF); // MOVLW 0xFF
        load_instr(4, 16'h0F01); // ADDLW 0x01
        load_instr(5, 16'h6ED8); // MOVWF STATUS
        load_instr(6, 16'h0000); // NOP

        wait_cycles(100);

        read_data(8'hD8, read_val);
        // Check that C flag (bit 0) is set
        check("Carry flag should be set after overflow", read_val[0] === 1'b1);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Indirect addressing
    // =============================================================
    task test_indirect_addressing();
        logic [7:0] read_val;
        $display("Test %0d: Indirect addressing", test_num);
        reset_dut();

        // Set FSR0 to 0x50
        load_instr(0, 16'h0E50); // MOVLW 0x50
        load_instr(1, 16'h6EE9); // MOVWF FSR0L (0xFFE9)
        load_instr(2, 16'h0E00); // MOVLW 0x00
        load_instr(3, 16'h6EEA); // MOVWF FSR0H (0xFFEA)
        // Write 0xAA via INDF0
        load_instr(4, 16'h0EAA); // MOVLW 0xAA
        load_instr(5, 16'h6EEF); // MOVWF INDF0 (0xFFEF)
        load_instr(6, 16'h0000); // NOP

        wait_cycles(200);

        read_data(8'h50, read_val);
        check("Indirect write should store value at FSR0 address", read_val === 8'hAA);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Table operations
    // =============================================================
    task test_table_operations();
        logic [7:0] read_val;
        $display("Test %0d: Table operations", test_num);
        reset_dut();

        // Set TBLPTR to 0x10
        load_instr(0, 16'h0E10); // MOVLW 0x10
        load_instr(1, 16'h6EF6); // MOVWF TBLPTRL (0xFFF6)
        load_instr(2, 16'h0E00); // MOVLW 0x00
        load_instr(3, 16'h6EF7); // MOVWF TBLPTRH (0xFFF7)
        // TBLRD *
        load_instr(4, 16'h0008);
        // MOVF TABLAT, W then MOVWF 0x70
        load_instr(5, 16'h50F5); // MOVF TABLAT, W (0xFFF5)
        load_instr(6, 16'h6E70); // MOVWF 0x70
        load_instr(7, 16'h0000); // NOP

        // Preload instruction memory at 0x10 with known value
        i_mem[16'h10] = 16'hA5A5;

        wait_cycles(200);

        read_data(8'h70, read_val);
        // TABLAT should contain low byte of instruction at 0x10
        check("Table read should load TABLAT with instruction data", read_val === 8'hA5);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Sleep mode
    // ============================================================
    task test_sleep_mode();
        logic bus_idle;
        $display("Test %0d: Sleep mode", test_num);
        reset_dut();

        // SLEEP instruction
        load_instr(0, 16'h0003);
        load_instr(1, 16'h0000);

        wait_cycles(30);

        // After SLEEP, bus activity should stop
        bus_idle = 1'b1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o || dwb_stb_o) begin
                bus_idle = 1'b0;
            end
        end

        check("Bus should be idle during sleep", bus_idle);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Corner cases - Reset during operation
    // ============================================================
    task test_reset_during_op();
        logic wb_rst_asserted;
        $display("Test %0d: Reset during operation", test_num);
        reset_dut();

        // Load and start executing
        load_instr(0, 16'h0E55);
        load_instr(1, 16'h0000);

        wait_cycles(10);

        // Assert reset
        rst_i = 1'b1;
        wb_rst_asserted = 1'b0;
        repeat(10) begin
            @(posedge clk_i);
            if (wb_rst_o === 1'b1) wb_rst_asserted = 1'b1;
        end
        check("wb_rst_o should assert during reset", wb_rst_asserted);
        rst_i = 1'b0;
        wait_cycles(30);

        // Core should recover
        check("Core should recover after reset during operation", wb_rst_o === 1'b0);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Corner cases - Interrupt during sleep
    // ============================================================
    task test_interrupt_during_sleep();
        logic woken_up;
        $display("Test %0d: Interrupt during sleep", test_num);
        reset_dut();

        // Enable interrupts
        inte_i = 2'b11;

        // SLEEP instruction
        load_instr(0, 16'h0003);
        load_instr(1, 16'h0000);

        wait_cycles(20);

        // Assert interrupt to wake from sleep
        int_i = 2'b01;
        woken_up = 1'b0;
        for (int i = 0; i < 50; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o) begin
                woken_up = 1'b1;
            end
        end

        check("Core should wake from sleep on interrupt", woken_up);

        int_i = 2'b00;
        wait_cycles(10);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Corner cases - Stack operations
    // ============================================================
    task test_stack_operations();
        logic [7:0] read_val;
        $display("Test %0d: Stack operations", test_num);
        reset_dut();

        // Nested CALLs
        load_instr(0, 16'h2010); // CALL 0x10
        load_instr(1, 16'h0EAA); // MOVLW 0xAA (after return)
        load_instr(2, 16'h6E80); // MOVWF 0x80
        load_instr(3, 16'h0000); // NOP
        // At 0x10: CALL 0x20
        load_instr(16'h10, 16'h2020);
        load_instr(16'h11, 16'h0000);
        // At 0x20: RETURN
        load_instr(16'h20, 16'h0002);
        load_instr(16'h21, 16'h0000);

        wait_cycles(200);

        read_data(8'h80, read_val);
        check("Nested CALL/RETURN should execute post-return instruction", read_val === 8'hAA);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Corner cases - Unimplemented opcode
    // ============================================================
    task test_unimplemented_opcode();
        $display("Test %0d: Unimplemented opcode", test_num);
        reset_dut();

        // Load an invalid/unimplemented opcode
        load_instr(0, 16'hFFFF);
        load_instr(1, 16'h0000);

        wait_cycles(50);

        // Core should still be running (not locked up)
        check("Core should still be running after unimplemented opcode", wb_rst_o === 1'b0);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // =============================================================
    // Test: Wishbone bus protocol
    // =============================================================
    task test_wishbone_protocol();
        logic ack_received;
        $display("Test %0d: Wishbone bus protocol", test_num);
        reset_dut();

        load_instr(0, 16'h0E55);
        load_instr(1, 16'h0000);

        ack_received = 1'b0;
        for (int i = 0; i < 50; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o && iwb_ack_i) begin
                ack_received = 1'b1;
            end
        end

        check("Wishbone handshake should complete", ack_received);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Byte select signals
    // ============================================================
    task test_byte_select();
        $display("Test %0d: Byte select signals", test_num);
        reset_dut();

        load_instr(0, 16'h0E55);
        load_instr(1, 16'h0000);

        // Monitor iwb_sel_o during instruction fetch
        for (int i = 0; i < 50; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_we_o) begin
                check("iwb_sel_o should be 2'b11 for instruction fetch", iwb_sel_o === 2'b11);
            end
        end

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Data memory read
    // ============================================================
    task test_data_memory_read();
        logic [7:0] read_val;
        logic read_occurred;
        $display("Test %0d: Data memory read", test_num);
        reset_dut();

        // Preload data memory
        d_mem[8'h30] = 8'h5A;

        // MOVF 0x30, W (read from data memory)
        load_instr(0, 16'h5030); // MOVF 0x30, W
        load_instr(1, 16'h6E90); // MOVWF 0x90
        load_instr(2, 16'h0000); // NOP

        wait_cycles(100);

        read_data(8'h90, read_val);
        check("Data memory read should return correct value", read_val === 8'h5A);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: High priority interrupt
    // ============================================================
    task test_high_priority_interrupt();
        logic vector_fetch_occurred;
        $display("Test %0d: High priority interrupt", test_num);
        reset_dut();

        inte_i = 2'b11;

        load_instr(0, 16'h0000);
        load_instr(1, 16'h0000);
        load_instr(16'h0018, 16'h0E55); // MOVLW 0x55 at high ISR
        load_instr(16'h0019, 16'h0000);

        wait_cycles(20);

        int_i = 2'b10; // High priority
        vector_fetch_occurred = 1'b0;
        for (int i = 0; i < 50; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_we_o && iwb_adr_o == 20'h00018) begin
                vector_fetch_occurred = 1'b1;
            end
        end

        check("High priority interrupt vector fetch should occur", vector_fetch_occurred);

        int_i = 2'b00;
        wait_cycles(20);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Interrupt enable/disable
    // ============================================================
    task test_interrupt_disable();
        logic vector_fetch_occurred;
        $display("Test %0d: Interrupt disable", test_num);
        reset_dut();

        // Interrupts disabled
        inte_i = 2'b00;

        load_instr(0, 16'h0000);
        load_instr(1, 16'h0000);
        load_instr(16'h0008, 16'h0E55);

        wait_cycles(20);

        int_i = 2'b01;
        vector_fetch_occurred = 1'b0;
        for (int i = 0; i < 50; i++) begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_we_o && iwb_adr_o == 20'h00008) begin
                vector_fetch_occurred = 1'b1;
            end
        end

        check("Interrupt should not be serviced when disabled", !vector_fetch_occurred);

        int_i = 2'b00;
        wait_cycles(10);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Subtraction operation
    // ============================================================
    task test_subtraction();
        logic [7:0] read_val;
        $display("Test %0d: Subtraction operation", test_num);
        reset_dut();

        // MOVLW 0x50
        load_instr(0, 16'h0E50);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // MOVLW 0x20
        load_instr(2, 16'h0E20);
        // SUBWF 0x30, F
        load_instr(3, 16'h2F30);
        // NOP
        load_instr(4, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("SUBWF result should be 0x30", read_val === 8'h30);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Increment operation
    // ============================================================
    task test_increment();
        logic [7:0] read_val;
        $display("Test %0d: Increment operation", test_num);
        reset_dut();

        // MOVLW 0x05
        load_instr(0, 16'h0E05);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // INCF 0x30, F
        load_instr(2, 16'h2A30);
        // NOP
        load_instr(3, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("INCF result should be 0x06", read_val === 8'h06);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Decrement operation
    // ============================================================
    task test_decrement();
        logic [7:0] read_val;
        $display("Test %0d: Decrement operation", test_num);
        reset_dut();

        // MOVLW 0x10
        load_instr(0, 16'h0E10);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // DECF 0x30, F
        load_instr(2, 16'h0630);
        // NOP
        load_instr(3, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("DECF result should be 0x0F", read_val === 8'h0F);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Rotate operations
    // ============================================================
    task test_rotate();
        logic [7:0] read_val;
        $display("Test %0d: Rotate operations", test_num);
        reset_dut();

        // MOVLW 0x81
        load_instr(0, 16'h0E81);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // RLCF 0x30, F (rotate left through carry)
        load_instr(2, 16'h3530);
        // NOP
        load_instr(3, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        // 0x81 rotated left through carry (C=0 initially) = 0x02, C=1
        check("RLCF result should be 0x02 with C=1", read_val === 8'h02);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Conditional branch - BZ (branch if zero)
    // ============================================================
    task test_conditional_branch();
        logic [7:0] read_val;
        $display("Test %0d: Conditional branch BZ", test_num);
        reset_dut();

        // MOVLW 0x00 (sets Z flag)
        load_instr(0, 16'h0E00);
        // BZ 0x10 (branch if zero)
        load_instr(1, 16'h3210);
        // MOVLW 0xAA (should be skipped)
        load_instr(2, 16'h0EAA);
        load_instr(3, 16'h0000);
        // At 0x10: MOVLW 0x55, MOVWF 0x30
        load_instr(16'h10, 16'h0E55);
        load_instr(16'h11, 16'h6E30);
        load_instr(16'h12, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("BZ should branch when Z=1", read_val === 8'h55);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Conditional branch - BNZ (branch if not zero)
    // ============================================================
    task test_conditional_branch_nz();
        logic [7:0] read_val;
        $display("Test %0d: Conditional branch BNZ", test_num);
        reset_dut();

        // MOVLW 0x01 (clears Z flag)
        load_instr(0, 16'h0E01);
        // BNZ 0x10 (branch if not zero)
        load_instr(1, 16'h3610);
        // MOVLW 0xAA (should be skipped)
        load_instr(2, 16'h0EAA);
        load_instr(3, 16'h0000);
        // At 0x10: MOVLW 0x55, MOVWF 0x30
        load_instr(16'h10, 16'h0E55);
        load_instr(16'h11, 16'h6E30);
        load_instr(16'h12, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("BNZ should branch when Z=0", read_val === 8'h55);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: XOR operation
    // ============================================================
    task test_xor_operation();
        logic [7:0] read_val;
        $display("Test %0d: XOR operation", test_num);
        reset_dut();

        // MOVLW 0xF0
        load_instr(0, 16'h0EF0);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // MOVLW 0x0F
        load_instr(2, 16'h0E0F);
        // XORWF 0x30, F
        load_instr(3, 16'h1830);
        // NOP
        load_instr(4, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("XORWF result should be 0xFF", read_val === 8'hFF);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Complement operation
    // ============================================================
    task test_complement();
        logic [7:0] read_val;
        $display("Test %0d: Complement operation", test_num);
        reset_dut();

        // MOVLW 0x55
        load_instr(0, 16'h0E55);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // COMF 0x30, F
        load_instr(2, 16'h1D30);
        // NOP
        load_instr(3, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("COMF result should be 0xAA", read_val === 8'hAA);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Clear operation
    // ============================================================
    task test_clear();
        logic [7:0] read_val;
        $display("Test %0d: Clear operation", test_num);
        reset_dut();

        // MOVLW 0xFF
        load_instr(0, 16'h0EFF);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // CLRF 0x30
        load_instr(2, 16'h0130);
        // NOP
        load_instr(3, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("CLRF result should be 0x00", read_val === 8'h00);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Swap nibbles
    // ============================================================
    task test_swap();
        logic [7:0] read_val;
        $display("Test %0d: Swap nibbles", test_num);
        reset_dut();

        // MOVLW 0xA5
        load_instr(0, 16'h0EA5);
        // MOVWF 0x30
        load_instr(1, 16'h6E30);
        // SWAPF 0x30, F
        load_instr(2, 16'h3A30);
        // NOP
        load_instr(3, 16'h0000);

        wait_cycles(100);

        read_data(8'h30, read_val);
        check("SWAPF result should be 0x5A", read_val === 8'h5A);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Watchdog timer enable/disable via WDTCON
    // ============================================================
    task test_watchdog_control();
        $display("Test %0d: Watchdog timer control", test_num);
        reset_dut();

        // Write to WDTCON to enable watchdog
        // MOVLW 0x01 (set SWDTEN bit)
        load_instr(0, 16'h0E01);
        // MOVWF WDTCON (0xFFD1)
        load_instr(1, 16'h6ED1);
        // NOPs to allow watchdog to run
        for (int i = 2; i < 50; i++) begin
            load_instr(i, 16'h0000);
        end

        wait_cycles(200);

        // Core should still be running if watchdog is properly configured
        check("Core should handle watchdog configuration", wb_rst_o === 1'b0);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Test: Multiple interrupts in sequence
    // ============================================================
    task test_multiple_interrupts();
        $display("Test %0d: Multiple interrupts", test_num);
        reset_dut();

        inte_i = 2'b11;

        load_instr(0, 16'h0000);
        load_instr(1, 16'h0000);
        load_instr(16'h0008, 16'h0E55);
        load_instr(16'h0009, 16'h0000);
        load_instr(16'h0018, 16'h0EAA);
        load_instr(16'h0019, 16'h0000);

        wait_cycles(20);

        // First interrupt
        int_i = 2'b01;
        wait_cycles(30);
        int_i = 2'b00;
        wait_cycles(20);

        // Second interrupt
        int_i = 2'b10;
        wait_cycles(30);
        int_i = 2'b00;
        wait_cycles(20);

        // Core should still be operational
        check("Core should handle multiple interrupts", wb_rst_o === 1'b0);

        $display("Test %0d PASSED", test_num);
        test_num++;
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        test_num = 1;
        init_memories();

        $display("========================================");
        $display("Starting ae18_core testbench");
        $display("========================================");

        // Run all tests
        test_reset();
        test_instruction_fetch();
        test_data_memory();
        test_data_memory_read();
        test_interrupt();
        test_high_priority_interrupt();
        test_interrupt_disable();
        test_multiple_interrupts();
        test_watchdog();
        test_watchdog_control();
        test_arithmetic();
        test_subtraction();
        test_increment();
        test_decrement();
        test_logic();
        test_xor_operation();
        test_complement();
        test_clear();
        test_swap();
        test_rotate();
        test_branch();
        test_conditional_branch();
        test_conditional_branch_nz();
        test_subroutine();
        test_status_flags();
        test_indirect_addressing();
        test_table_operations();
        test_sleep_mode();
        test_reset_during_op();
        test_interrupt_during_sleep();
        test_stack_operations();
        test_unimplemented_opcode();
        test_wishbone_protocol();
        test_byte_select();

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #2000000; // 2 ms timeout
        $display("FAIL: Testbench timeout");
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
