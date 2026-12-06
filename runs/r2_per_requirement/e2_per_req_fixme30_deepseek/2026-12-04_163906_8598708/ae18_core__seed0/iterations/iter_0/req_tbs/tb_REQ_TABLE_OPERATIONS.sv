`timescale 1ns/1ps

module tb_REQ_TABLE_OPERATIONS;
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
    integer errors = 0;
    logic [15:0] instruction_mem [0:2**ISIZ-1];
    logic [7:0] data_mem [0:2**DSIZ-1];
    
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
    always #5 clk_i = ~clk_i;
    
    // Instruction memory model
    always @(posedge clk_i) begin
        if (iwb_stb_o && iwb_we_o) begin
            if (iwb_sel_o[0]) instruction_mem[iwb_adr_o][7:0] <= iwb_dat_o[7:0];
            if (iwb_sel_o[1]) instruction_mem[iwb_adr_o][15:8] <= iwb_dat_o[15:8];
        end
    end
    
    always @(*) begin
        if (iwb_stb_o && !iwb_we_o)
            iwb_dat_i = instruction_mem[iwb_adr_o];
        else
            iwb_dat_i = 16'h0000;
    end
    
    // Data memory model
    always @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o)
            data_mem[dwb_adr_o] <= dwb_dat_o;
    end
    
    always @(*) begin
        if (dwb_stb_o && !dwb_we_o)
            dwb_dat_i = data_mem[dwb_adr_o];
        else
            dwb_dat_i = 8'h00;
    end
    
    // Acknowledge generation
    always @(posedge clk_i) begin
        iwb_ack_i <= iwb_stb_o;
        dwb_ack_i <= dwb_stb_o;
    end
    
    // Helper tasks
    task reset_dut;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat(4) @(posedge clk_i);
        rst_i = 0;
        repeat(4) @(posedge clk_i);
    endtask
    
    task load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        instruction_mem[addr] = instr;
    endtask
    
    task wait_for_ack;
        wait(iwb_ack_i || dwb_ack_i);
        @(posedge clk_i);
    endtask
    
    // Test: Table read operations
    task test_table_read;
        // Setup: Load instruction to read table
        // TBLRD* instruction format: 0000 0000 0000 1000 (TBLRD)
        // We'll use direct instruction encoding for table operations
        // TBLRD: 0000 0000 0000 1000
        // TBLRD*: 0000 0000 0000 1001 (inc), 1010 (dec), 1011 (pre)
        
        // Initialize TBLPTR to known address
        // Write to TBLPTRL (0xFFF6), TBLPTRH (0xFFF7), TBLPTRU (0xFFF8)
        // Using MOVWF instructions to set table pointer
        // MOVWF TBLPTRL: 0000 0000 0110 0110 (opcode for MOVWF with address)
        // For simplicity, we'll directly set memory and use table operations
        
        // Test 1: Table read (no increment)
        // Set TBLPTR to 0x00010
        // Write TBLPTRL = 0x10, TBLPTRH = 0x00, TBLPTRU = 0x00
        // Load instruction TBLRD at address 0
        load_instruction(0, 16'h0008); // TBLRD
        
        // Set up table pointer via data memory writes
        // Write to TBLPTRL (0xFFF6)
        data_mem[8'hF6] = 8'h10;
        // Write to TBLPTRH (0xFFF7)
        data_mem[8'hF7] = 8'h00;
        // Write to TBLPTRU (0xFFF8)
        data_mem[8'hF8] = 8'h00;
        
        // Place test data in instruction memory
        instruction_mem[16'h10] = 16'hA5A5;
        
        // Execute
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check TABLAT (0xFFF5) contains low byte of instruction memory
        if (data_mem[8'hF5] !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read failed - TABLAT = %02h, expected A5", data_mem[8'hF5]);
        end
        
        // Check TBLPTR unchanged
        if (data_mem[8'hF6] !== 8'h10 || data_mem[8'hF7] !== 8'h00 || data_mem[8'hF8] !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer changed after TBLRD");
        end
    endtask
    
    task test_table_read_inc;
        // Test 2: Table read with increment
        load_instruction(0, 16'h0009); // TBLRD*+
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h10;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Place test data
        instruction_mem[16'h10] = 16'hA5A5;
        instruction_mem[16'h11] = 16'h5A5A;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check TABLAT
        if (data_mem[8'hF5] !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read inc failed - TABLAT = %02h, expected A5", data_mem[8'hF5]);
        end
        
        // Check TBLPTR incremented
        if (data_mem[8'hF6] !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer not incremented after TBLRD*+ - got %02h, expected 11", data_mem[8'hF6]);
        end
    endtask
    
    task test_table_read_dec;
        // Test 3: Table read with decrement
        load_instruction(0, 16'h000A); // TBLRD*-
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h10;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Place test data
        instruction_mem[16'h10] = 16'hA5A5;
        instruction_mem[16'h0F] = 16'h5A5A;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check TABLAT
        if (data_mem[8'hF5] !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read dec failed - TABLAT = %02h, expected A5", data_mem[8'hF5]);
        end
        
        // Check TBLPTR decremented
        if (data_mem[8'hF6] !== 8'h0F) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer not decremented after TBLRD*- - got %02h, expected 0F", data_mem[8'hF6]);
        end
    endtask
    
    task test_table_read_pre;
        // Test 4: Table read with pre-increment
        load_instruction(0, 16'h000B); // TBLRD+*
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h10;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Place test data
        instruction_mem[16'h11] = 16'hA5A5;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check TABLAT (should read from incremented address)
        if (data_mem[8'hF5] !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read pre failed - TABLAT = %02h, expected A5", data_mem[8'hF5]);
        end
        
        // Check TBLPTR incremented
        if (data_mem[8'hF6] !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer not pre-incremented - got %02h, expected 11", data_mem[8'hF6]);
        end
    end
    
    task test_table_write;
        // Test 5: Table write
        load_instruction(0, 16'h000C); // TBLWT
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h20;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Set TABLAT
        data_mem[8'hF5] = 8'h3C;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check instruction memory written
        if (instruction_mem[16'h20] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write failed - mem[20] = %04h, expected 003C", instruction_mem[16'h20]);
        end
        
        // Check TBLPTR unchanged
        if (data_mem[8'hF6] !== 8'h20) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer changed after TBLWT");
        end
    end
    
    task test_table_write_inc;
        // Test 6: Table write with increment
        load_instruction(0, 16'h000D); // TBLWT*+
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h20;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Set TABLAT
        data_mem[8'hF5] = 8'h3C;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check instruction memory written
        if (instruction_mem[16'h20] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write inc failed - mem[20] = %04h, expected 003C", instruction_mem[16'h20]);
        end
        
        // Check TBLPTR incremented
        if (data_mem[8'hF6] !== 8'h21) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer not incremented after TBLWT*+ - got %02h, expected 21", data_mem[8'hF6]);
        end
    end
    
    task test_table_write_dec;
        // Test 7: Table write with decrement
        load_instruction(0, 16'h000E); // TBLWT*-
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h20;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Set TABLAT
        data_mem[8'hF5] = 8'h3C;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check instruction memory written
        if (instruction_mem[16'h20] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write dec failed - mem[20] = %04h, expected 003C", instruction_mem[16'h20]);
        end
        
        // Check TBLPTR decremented
        if (data_mem[8'hF6] !== 8'h1F) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer not decremented after TBLWT*- - got %02h, expected 1F", data_mem[8'hF6]);
        end
    end
    
    task test_table_write_pre;
        // Test 8: Table write with pre-increment
        load_instruction(0, 16'h000F); // TBLWT+*
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h20;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Set TABLAT
        data_mem[8'hF5] = 8'h3C;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check instruction memory written at incremented address
        if (instruction_mem[16'h21] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write pre failed - mem[21] = %04h, expected 003C", instruction_mem[16'h21]);
        end
        
        // Check TBLPTR incremented
        if (data_mem[8'hF6] !== 8'h21) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer not pre-incremented - got %02h, expected 21", data_mem[8'hF6]);
        end
    end
    
    task test_table_pointer_inc;
        // Test 9: Table pointer increment (via TBLRD*+)
        load_instruction(0, 16'h0009); // TBLRD*+
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h30;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Place test data
        instruction_mem[16'h30] = 16'hA5A5;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check TBLPTR incremented
        if (data_mem[8'hF6] !== 8'h31) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer increment failed - got %02h, expected 31", data_mem[8'hF6]);
        end
    end
    
    task test_table_pointer_dec;
        // Test 10: Table pointer decrement (via TBLRD*-)
        load_instruction(0, 16'h000A); // TBLRD*-
        
        // Set up table pointer
        data_mem[8'hF6] = 8'h30;
        data_mem[8'hF7] = 8'h00;
        data_mem[8'hF8] = 8'h00;
        
        // Place test data
        instruction_mem[16'h30] = 16'hA5A5;
        
        reset_dut;
        repeat(10) @(posedge clk_i);
        
        // Check TBLPTR decremented
        if (data_mem[8'hF6] !== 8'h2F) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer decrement failed - got %02h, expected 2F", data_mem[8'hF6]);
        end
    end
    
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
        
        // Initialize memories
        for (int i = 0; i < 2**ISIZ; i++) instruction_mem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) data_mem[i] = 8'h00;
        
        // Run tests
        test_table_read;
        test_table_read_inc;
        test_table_read_dec;
        test_table_read_pre;
        test_table_write;
        test_table_write_inc;
        test_table_write_dec;
        test_table_write_pre;
        test_table_pointer_inc;
        test_table_pointer_dec;
        
        $display("PASS: [REQ_TABLE_OPERATIONS]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Simulation timeout");
    end
    
endmodule
