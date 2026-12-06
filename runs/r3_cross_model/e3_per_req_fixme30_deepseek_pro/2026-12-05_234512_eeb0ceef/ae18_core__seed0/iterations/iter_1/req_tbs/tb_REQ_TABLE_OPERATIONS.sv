// Testbench for REQ_TABLE_OPERATIONS
// Verifies table read/write operations on ae18_core
module tb_REQ_TABLE_OPERATIONS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;

    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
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
        .dwb_we_o(dwb_we_o)
    );

    // Memory models
    logic [15:0] instr_mem [0:((1<<ISIZ)-1)];
    logic [7:0]  data_mem  [0:((1<<DSIZ)-1)];

    // Expected state tracking
    logic [7:0]  expected_tablat;
    logic [20:0] expected_tblptr;
    logic [7:0]  expected_data_mem [0:((1<<DSIZ)-1)];

    // Monitored SFR values
    logic [7:0]  monitored_tablat;
    logic [20:0] monitored_tblptr;

    // Transaction detection flags
    logic        iwb_write_detected;
    logic [15:0] iwb_write_data;
    logic [20:0] iwb_write_addr;
    logic        dwb_write_detected;
    logic [7:0]  dwb_write_data;
    logic [DSIZ-1:0] dwb_write_addr;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response generation - instruction memory
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Wishbone response generation - data memory
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= 1'b1;
                if (dwb_we_o) begin
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end else begin
                    dwb_dat_i <= data_mem[dwb_adr_o];
                end
            end else begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Handle instruction memory writes (for table write operations)
    always_ff @(posedge clk_i) begin
        if (!rst_i && iwb_stb_o && iwb_we_o && iwb_ack_i) begin
            if (iwb_sel_o[0]) instr_mem[iwb_adr_o[ISIZ-1:1]][7:0] <= iwb_dat_o[7:0];
            if (iwb_sel_o[1]) instr_mem[iwb_adr_o[ISIZ-1:1]][15:8] <= iwb_dat_o[15:8];
            iwb_write_detected <= 1'b1;
            iwb_write_data <= iwb_dat_o;
            iwb_write_addr <= {5'b0, iwb_adr_o};
        end else begin
            iwb_write_detected <= 1'b0;
        end
    end

    // Monitor TABLAT writes (SFR at 0xFFF5)
    always_ff @(posedge clk_i) begin
        if (!rst_i && dwb_stb_o && dwb_we_o && dwb_ack_i && dwb_adr_o == 12'hFF5) begin
            monitored_tablat <= dwb_dat_o;
        end
    end

    // Monitor TBLPTR writes
    always_ff @(posedge clk_i) begin
        if (!rst_i && dwb_stb_o && dwb_we_o && dwb_ack_i) begin
            case (dwb_adr_o)
                12'hFF6: monitored_tblptr[7:0] <= dwb_dat_o;
                12'hFF7: monitored_tblptr[15:8] <= dwb_dat_o;
                12'hFF8: monitored_tblptr[20:16] <= dwb_dat_o[4:0];
            endcase
        end
    end

    // Monitor data memory writes for SFR tracking
    always_ff @(posedge clk_i) begin
        if (!rst_i && dwb_stb_o && dwb_we_o && dwb_ack_i) begin
            dwb_write_detected <= 1'b1;
            dwb_write_data <= dwb_dat_o;
            dwb_write_addr <= dwb_adr_o;
        end else begin
            dwb_write_detected <= 1'b0;
        end
    end

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk_i);
    endtask

    // Task to apply reset
    task automatic apply_reset;
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        iwb_write_detected <= 1'b0;
        dwb_write_detected <= 1'b0;
        monitored_tablat <= 8'h00;
        monitored_tblptr <= 21'h000000;
        wait_clks(5);
        rst_i <= 1'b0;
        wait_clks(2);
    endtask

    // Task to initialize instruction memory
    task automatic init_instr_mem(input logic [ISIZ-1:0] addr, input logic [15:0] instr);
        instr_mem[addr[ISIZ-1:1]] = instr;
    endtask

    // Task to initialize data memory
    task automatic init_data_mem(input logic [DSIZ-1:0] addr, input logic [7:0] data);
        data_mem[addr] = data;
        expected_data_mem[addr] = data;
    endtask

    // Task to set up a program in instruction memory starting at address 0
    task automatic load_program(input logic [15:0] instructions [], input int count);
        int i;
        for (i = 0; i < count; i++) begin
            instr_mem[i] = instructions[i];
        end
    endtask

    // Task to execute a program and wait for completion
    // Monitors bus activity and returns when the program counter reaches a specific address
    // or after a timeout
    task automatic run_program(input int timeout_cycles);
        int cycle_count;
        cycle_count = 0;
        while (cycle_count < timeout_cycles) begin
            @(posedge clk_i);
            cycle_count++;
            // Check if core is idle (no strobes for several cycles)
            // This is a heuristic; we'll rely on timeout for now
        end
    endtask

    // Task to verify table read operation
    task automatic verify_table_read(
        input logic [15:0] tblrd_instr,
        input logic [20:0] initial_tblptr,
        input logic [20:0] expected_final_tblptr,
        input logic [7:0] expected_tablat_data,
        input string op_name
    );
        logic [ISIZ-1:0] pc;
        logic [20:0] word_addr;
        logic [15:0] mem_word;
        logic [20:0] read_addr;
        logic [7:0] captured_tablat;
        logic tablat_captured;
        int cycle_count;
        logic [15:0] program [0:31];
        int prog_idx;

        $display("Verifying %s", op_name);
        apply_reset();

        // Determine the actual read address
        if (tblrd_instr[3:0] == 4'hB) begin  // MXTBL_RDPRE - pre-increment
            read_addr = initial_tblptr + 21'h1;
        end else begin
            read_addr = initial_tblptr;
        end

        // Set up program memory at the target word address
        word_addr = read_addr >> 1;
        mem_word = 16'h0000;
        if (read_addr[0] == 1'b0) begin
            // Even byte address: low byte of word
            mem_word = {8'hAA, expected_tablat_data};
        end else begin
            // Odd byte address: high byte of word
            mem_word = {expected_tablat_data, 8'hAA};
        end
        instr_mem[word_addr] = mem_word;

        // Build program to set up TBLPTR and execute table read
        prog_idx = 0;

        // Set BSR to 0x0F for SFR access
        program[prog_idx++] = 16'h0E0F;  // MOVLW 0x0F
        program[prog_idx++] = 16'h6EE0;  // MOVWF 0xFE0 (BSR)

        // Set TBLPTRL
        program[prog_idx++] = {8'h0E, initial_tblptr[7:0]};   // MOVLW TBLPTRL
        program[prog_idx++] = 16'h6EF6;                        // MOVWF 0xFF6

        // Set TBLPTRH
        program[prog_idx++] = {8'h0E, initial_tblptr[15:8]};  // MOVLW TBLPTRH
        program[prog_idx++] = 16'h6EF7;                        // MOVWF 0xFF7

        // Set TBLPTRU
        program[prog_idx++] = {8'h0E, initial_tblptr[20:16]}; // MOVLW TBLPTRU
        program[prog_idx++] = 16'h6EF8;                        // MOVWF 0xFF8

        // Execute table read instruction
        program[prog_idx++] = tblrd_instr;

        // After table read, move TABLAT to a data memory location for verification
        // MOVF TABLAT,W (TABLAT at 0xFF5)
        program[prog_idx++] = 16'h50F5;  // MOVF 0xFF5, W
        // MOVWF to data memory at address 0x000
        program[prog_idx++] = 16'h6E00;  // MOVWF 0x000 (BSR=0x0F, so this is 0xF00? No, need BSR=0)
        // Actually, we need to set BSR back to 0 for data memory access
        // Let's use a different approach: just monitor the bus

        // Load program into memory
        load_program(program, prog_idx);

        // Run the program
        tablat_captured = 1'b0;
        captured_tablat = 8'h00;
        cycle_count = 0;

        while (cycle_count < 200) begin
            @(posedge clk_i);
            cycle_count++;

            // Capture TABLAT write
            if (dwb_write_detected && dwb_write_addr == 12'hFF5) begin
                captured_tablat = dwb_write_data;
                tablat_captured = 1'b1;
            end
        end

        // Verify TABLAT was written
        if (!tablat_captured) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TABLAT was not written", op_name);
        end

        if (captured_tablat !== expected_tablat_data) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TABLAT mismatch: expected %h, got %h",
                   op_name, expected_tablat_data, captured_tablat);
        end

        // Verify TBLPTR was updated correctly
        if (monitored_tblptr !== expected_final_tblptr) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TBLPTR mismatch: expected %h, got %h",
                   op_name, expected_final_tblptr, monitored_tblptr);
        end

        $display("  %s PASSED", op_name);
    endtask

    // Task to verify table write operation
    task automatic verify_table_write(
        input logic [15:0] tblwt_instr,
        input logic [20:0] initial_tblptr,
        input logic [20:0] expected_final_tblptr,
        input logic [7:0] write_data,
        input string op_name
    );
        logic [20:0] word_addr;
        logic [20:0] write_addr;
        logic [15:0] expected_mem_word;
        logic [15:0] actual_mem_word;
        logic [15:0] program [0:31];
        int prog_idx;
        int cycle_count;
        logic write_captured;
        logic [15:0] captured_iwb_data;
        logic [20:0] captured_iwb_addr;

        $display("Verifying %s", op_name);
        apply_reset();

        // Determine the actual write address
        if (tblwt_instr[3:0] == 4'hF) begin  // MXTBL_WTPRE - pre-increment
            write_addr = initial_tblptr + 21'h1;
        end else begin
            write_addr = initial_tblptr;
        end

        // Build program to set up TBLPTR, TABLAT, and execute table write
        prog_idx = 0;

        // Set BSR to 0x0F for SFR access
        program[prog_idx++] = 16'h0E0F;  // MOVLW 0x0F
        program[prog_idx++] = 16'h6EE0;  // MOVWF 0xFE0 (BSR)

        // Set TBLPTRL
        program[prog_idx++] = {8'h0E, initial_tblptr[7:0]};
        program[prog_idx++] = 16'h6EF6;

        // Set TBLPTRH
        program[prog_idx++] = {8'h0E, initial_tblptr[15:8]};
        program[prog_idx++] = 16'h6EF7;

        // Set TBLPTRU
        program[prog_idx++] = {8'h0E, initial_tblptr[20:16]};
        program[prog_idx++] = 16'h6EF8;

        // Load TABLAT with write data
        program[prog_idx++] = {8'h0E, write_data};  // MOVLW write_data
        program[prog_idx++] = 16'h6EF5;              // MOVWF 0xFF5 (TABLAT)

        // Execute table write instruction
        program[prog_idx++] = tblwt_instr;

        // Load program into memory
        load_program(program, prog_idx);

        // Run the program and capture the IWB write
        write_captured = 1'b0;
        captured_iwb_data = 16'h0000;
        captured_iwb_addr = 21'h000000;
        cycle_count = 0;

        while (cycle_count < 200) begin
            @(posedge clk_i);
            cycle_count++;

            // Capture IWB write
            if (iwb_write_detected) begin
                captured_iwb_data = iwb_write_data;
                captured_iwb_addr = iwb_write_addr;
                write_captured = 1'b1;
            end
        end

        // Verify that a write to instruction memory occurred
        if (!write_captured) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - No instruction memory write detected", op_name);
        end

        // Verify the write address
        if (captured_iwb_addr[ISIZ-1:0] !== write_addr[ISIZ-1:0]) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - Write address mismatch: expected %h, got %h",
                   op_name, write_addr[ISIZ-1:0], captured_iwb_addr[ISIZ-1:0]);
        end

        // Verify the written data
        // The core writes a 16-bit word with the byte in the correct position
        word_addr = write_addr >> 1;
        actual_mem_word = instr_mem[word_addr];

        if (write_addr[0] == 1'b0) begin
            // Even byte address: low byte should be write_data
            if (actual_mem_word[7:0] !== write_data) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - Write data mismatch at even address: expected %h in low byte, got %h",
                       op_name, write_data, actual_mem_word[7:0]);
            end
        end else begin
            // Odd byte address: high byte should be write_data
            if (actual_mem_word[15:8] !== write_data) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - Write data mismatch at odd address: expected %h in high byte, got %h",
                       op_name, write_data, actual_mem_word[15:8]);
            end
        end

        // Verify TBLPTR was updated correctly
        if (monitored_tblptr !== expected_final_tblptr) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TBLPTR mismatch: expected %h, got %h",
                   op_name, expected_final_tblptr, monitored_tblptr);
        end

        $display("  %s PASSED", op_name);
    endtask

    // Main test sequence
    task automatic run_table_tests;
        // Test 1: TABLE_READ (MXTBL_RD = 4'h8)
        // Read byte from program memory at current table pointer into TABLAT
        // TBLPTR unchanged
        verify_table_read(
            .tblrd_instr(16'h0008),
            .initial_tblptr(21'h000010),
            .expected_final_tblptr(21'h000010),
            .expected_tablat_data(8'h42),
            .op_name("TABLE_READ")
        );

        // Test 2: TABLE_READ with post-increment (MXTBL_RDINC = 4'h9)
        // Read byte, then increment TBLPTR
        verify_table_read(
            .tblrd_instr(16'h0009),
            .initial_tblptr(21'h000020),
            .expected_final_tblptr(21'h000021),
            .expected_tablat_data(8'hAB),
            .op_name("TABLE_READ_INC")
        );

        // Test 3: TABLE_READ with post-decrement (MXTBL_RDDEC = 4'hA)
        // Read byte, then decrement TBLPTR
        verify_table_read(
            .tblrd_instr(16'h000A),
            .initial_tblptr(21'h000030),
            .expected_final_tblptr(21'h00002F),
            .expected_tablat_data(8'hCD),
            .op_name("TABLE_READ_DEC")
        );

        // Test 4: TABLE_READ with pre-increment (MXTBL_RDPRE = 4'hB)
        // Increment TBLPTR, then read byte
        verify_table_read(
            .tblrd_instr(16'h000B),
            .initial_tblptr(21'h000040),
            .expected_final_tblptr(21'h000041),
            .expected_tablat_data(8'hEF),
            .op_name("TABLE_READ_PRE")
        );

        // Test 5: TABLE_WRITE (MXTBL_WT = 4'hC)
        // Write byte from TABLAT to program memory at current TBLPTR
        // TBLPTR unchanged
        verify_table_write(
            .tblwt_instr(16'h000C),
            .initial_tblptr(21'h000050),
            .expected_final_tblptr(21'h000050),
            .write_data(8'h55),
            .op_name("TABLE_WRITE")
        );

        // Test 6: TABLE_WRITE with post-increment (MXTBL_WTINC = 4'hD)
        // Write byte, then increment TBLPTR
        verify_table_write(
            .tblwt_instr(16'h000D),
            .initial_tblptr(21'h000060),
            .expected_final_tblptr(21'h000061),
            .write_data(8'h66),
            .op_name("TABLE_WRITE_INC")
        );

        // Test 7: TABLE_WRITE with post-decrement (MXTBL_WTDEC = 4'hE)
        // Write byte, then decrement TBLPTR
        verify_table_write(
            .tblwt_instr(16'h000E),
            .initial_tblptr(21'h000070),
            .expected_final_tblptr(21'h00006F),
            .write_data(8'h77),
            .op_name("TABLE_WRITE_DEC")
        );

        // Test 8: TABLE_WRITE with pre-increment (MXTBL_WTPRE = 4'hF)
        // Increment TBLPTR, then write byte
        verify_table_write(
            .tblwt_instr(16'h000F),
            .initial_tblptr(21'h000080),
            .expected_final_tblptr(21'h000081),
            .write_data(8'h88),
            .op_name("TABLE_WRITE_PRE")
        );

        // Test 9: Table pointer increment verification
        // Verify that TBLPTR increments correctly across boundary
        verify_table_read(
            .tblrd_instr(16'h0009),  // TBLRD*+
            .initial_tblptr(21'h1FFFFE),
            .expected_final_tblptr(21'h1FFFFF),
            .expected_tablat_data(8'h99),
            .op_name("TABLE_POINTER_INC")
        );

        // Test 10: Table pointer decrement verification
        // Verify that TBLPTR decrements correctly across boundary
        verify_table_read(
            .tblrd_instr(16'h000A),  // TBLRD*-
            .initial_tblptr(21'h000001),
            .expected_final_tblptr(21'h000000),
            .expected_tablat_data(8'hAA),
            .op_name("TABLE_POINTER_DEC")
        );

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_TABLE_OPERATIONS]");
        $finish;
    endtask

    // Main initial block
    initial begin
        int i;

        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        iwb_write_detected = 1'b0;
        dwb_write_detected = 1'b0;
        monitored_tablat = 8'h00;
        monitored_tblptr = 21'h000000;

        // Initialize all memory to zero
        for (i = 0; i < (1<<ISIZ); i++) begin
            instr_mem[i] = 16'h0000;
        end
        for (i = 0; i < (1<<DSIZ); i++) begin
            data_mem[i] = 8'h00;
            expected_data_mem[i] = 8'h00;
        end

        // Run all tests
        run_table_tests();
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $display("FAIL: [REQ_TABLE_OPERATIONS] Timeout - tests did not complete");
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Timeout");
    end

endmodule
