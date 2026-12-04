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
    integer test_count = 0;
    integer timeout_count = 0;
    
    // Instruction memory model
    logic [15:0] imem [0:2**ISIZ-1];
    logic [15:0] imem_data;
    
    // Data memory model
    logic [7:0] dmem [0:2**DSIZ-1];
    logic [7:0] dmem_data;
    
    // DUT internal state tracking (for verification)
    logic [15:0] expected_tblptr;
    logic [7:0] expected_tablat;
    logic [15:0] expected_pc;
    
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
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Instruction memory access
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            imem_data = imem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else if (iwb_stb_o && iwb_we_o) begin
            imem[iwb_adr_o] <= iwb_dat_o;
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory access
    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o) begin
            dmem_data = dmem[dwb_adr_o];
            dwb_ack_i <= 1;
        end else if (dwb_stb_o && dwb_we_o) begin
            dmem[dwb_adr_o] <= dwb_dat_o;
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Assign data inputs
    assign iwb_dat_i = imem_data;
    assign dwb_dat_i = dmem_data;
    
    // Initialize
    initial begin
        int_i = 2'b00;
        inte_i = 2'b00;
        rst_i = 1;
        #20;
        rst_i = 0;
        #10;
        
        // Initialize memory
        for (int i = 0; i < 2**ISIZ; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) dmem[i] = 8'h00;
        
        // Initialize expected state
        expected_tblptr = 16'h0000;
        expected_tablat = 8'h00;
        expected_pc = 16'h0000;
        
        // Run tests
        test_table_read();
        test_table_read_inc();
        test_table_read_dec();
        test_table_read_pre();
        test_table_write();
        test_table_write_inc();
        test_table_write_dec();
        test_table_write_pre();
        test_table_pointer_inc();
        test_table_pointer_dec();
        
        $display("PASS: [REQ_TABLE_OPERATIONS]");
        $finish;
    end
    
    // Timeout watchdog
    always @(posedge clk_i) begin
        timeout_count <= timeout_count + 1;
        if (timeout_count > 10000) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Simulation timeout");
        end
    end
    
    // Task: Wait for instruction fetch with timeout
    task wait_for_fetch;
        integer wait_count;
        wait_count = 0;
        @(posedge clk_i);
        while (!iwb_stb_o || !iwb_ack_i) begin
            @(posedge clk_i);
            wait_count++;
            if (wait_count > 100) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Timeout waiting for instruction fetch");
            end
        end
    endtask
    
    // Task: Execute instruction and wait for completion
    task execute_instruction(input [15:0] instr);
        integer exec_count;
        exec_count = 0;
        imem[expected_pc] = instr;
        #1;
        wait_for_fetch;
        // Wait for instruction execution to complete
        @(posedge clk_i);
        while (iwb_stb_o) begin
            @(posedge clk_i);
            exec_count++;
            if (exec_count > 100) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Timeout waiting for instruction execution");
            end
        end
        expected_pc = expected_pc + 1;
    endtask
    
    // Task: Write to DUT register through data memory
    task write_register(input [15:0] addr, input [7:0] data);
        integer write_count;
        write_count = 0;
        // Wait for data bus idle
        while (dwb_stb_o) begin
            @(posedge clk_i);
            write_count++;
            if (write_count > 100) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Timeout waiting for data bus idle");
            end
        end
        // Write to data memory (this will be picked up by DUT)
        dmem[addr[DSIZ-1:0]] = data;
        #1;
    endtask
    
    // Task: Read DUT register through data memory
    task read_register(input [15:0] addr, output [7:0] data);
        integer read_count;
        read_count = 0;
        // Wait for data bus idle
        while (dwb_stb_o) begin
            @(posedge clk_i);
            read_count++;
            if (read_count > 100) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Timeout waiting for data bus idle");
            end
        end
        data = dmem[addr[DSIZ-1:0]];
        #1;
    endtask
    
    // Task: Test table read
    task test_table_read;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x1234, TABLAT = 0xAA
        write_register(16'hFFF6, 8'h34); // TBLPTRL
        write_register(16'hFFF7, 8'h12); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        write_register(16'hFFF5, 8'hAA); // TABLAT
        expected_tblptr = 16'h1234;
        expected_tablat = 8'hAA;
        imem[16'h1234] = 16'h55AA;
        
        // Execute TBLRD (MXTBL_RD = 4'h8)
        execute_instruction({4'h8, 12'h000});
        
        // Check TABLAT updated
        read_register(16'hFFF5, read_data);
        if (read_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read: TABLAT not updated correctly");
        end
        
        // Check TBLPTR unchanged
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'h34) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read: TBLPTR changed");
        end
        test_count++;
    endtask
    
    // Task: Test table read increment
    task test_table_read_inc;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x1000, TABLAT = 0x00
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h10); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        write_register(16'hFFF5, 8'h00); // TABLAT
        expected_tblptr = 16'h1000;
        expected_tablat = 8'h00;
        imem[16'h1000] = 16'h1234;
        
        // Execute TBLRDINC (MXTBL_RDINC = 4'h9)
        execute_instruction({4'h9, 12'h000});
        
        // Check TABLAT updated
        read_register(16'hFFF5, read_data);
        if (read_data !== 8'h34) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read inc: TABLAT not updated");
        end
        
        // Check TBLPTR incremented
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read inc: TBLPTR not incremented");
        end
        expected_tblptr = 16'h1001;
        test_count++;
    endtask
    
    // Task: Test table read decrement
    task test_table_read_dec;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x2000, TABLAT = 0x00
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h20); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        write_register(16'hFFF5, 8'h00); // TABLAT
        expected_tblptr = 16'h2000;
        expected_tablat = 8'h00;
        imem[16'h2000] = 16'h5678;
        
        // Execute TBLRDDEC (MXTBL_RDDEC = 4'hA)
        execute_instruction({4'hA, 12'h000});
        
        // Check TABLAT updated
        read_register(16'hFFF5, read_data);
        if (read_data !== 8'h78) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read dec: TABLAT not updated");
        end
        
        // Check TBLPTR decremented
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read dec: TBLPTR not decremented");
        end
        expected_tblptr = 16'h1FFF;
        test_count++;
    endtask
    
    // Task: Test table read pre-increment
    task test_table_read_pre;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x3000, TABLAT = 0x00
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h30); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        write_register(16'hFFF5, 8'h00); // TABLAT
        expected_tblptr = 16'h3000;
        expected_tablat = 8'h00;
        imem[16'h3001] = 16'h9ABC;
        
        // Execute TBLRDPRE (MXTBL_RDPRE = 4'hB)
        execute_instruction({4'hB, 12'h000});
        
        // Check TABLAT updated
        read_register(16'hFFF5, read_data);
        if (read_data !== 8'hBC) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read pre: TABLAT not updated");
        end
        
        // Check TBLPTR pre-incremented
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read pre: TBLPTR not pre-incremented");
        end
        expected_tblptr = 16'h3001;
        test_count++;
    endtask
    
    // Task: Test table write
    task test_table_write;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x4000, TABLAT = 0xCD
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h40); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        write_register(16'hFFF5, 8'hCD); // TABLAT
        expected_tblptr = 16'h4000;
        expected_tablat = 8'hCD;
        
        // Execute TBLWT (MXTBL_WT = 4'hC)
        execute_instruction({4'hC, 12'h000});
        
        // Check memory written
        if (imem[16'h4000] !== 16'h00CD) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write: memory not written correctly");
        end
        
        // Check TBLPTR unchanged
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write: TBLPTR changed");
        end
        test_count++;
    endtask
    
    // Task: Test table write increment
    task test_table_write_inc;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x5000, TABLAT = 0xEF
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h50); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        write_register(16'hFFF5, 8'hEF); // TABLAT
        expected_tblptr = 16'h5000;
        expected_tablat = 8'hEF;
        
        // Execute TBLWTINC (MXTBL_WTINC = 4'hD)
        execute_instruction({4'hD, 12'h000});
        
        // Check memory written
        if (imem[16'h5000] !== 16'h00EF) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write inc: memory not written");
        end
        
        // Check TBLPTR incremented
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write inc: TBLPTR not incremented");
        end
        expected_tblptr = 16'h5001;
        test_count++;
    endtask
    
    // Task: Test table write decrement
    task test_table_write_dec;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x6000, TABLAT = 0x12
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h60); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        write_register(16'hFFF5, 8'h12); // TABLAT
        expected_tblptr = 16'h6000;
        expected_tablat = 8'h12;
        
        // Execute TBLWTDEC (MXTBL_WTDEC = 4'hE)
        execute_instruction({4'hE, 12'h000});
        
        // Check memory written
        if (imem[16'h6000] !== 16'h0012) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write dec: memory not written");
        end
        
        // Check TBLPTR decremented
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write dec: TBLPTR not decremented");
        end
        expected_tblptr = 16'h5FFF;
        test_count++;
    endtask
    
    // Task: Test table write pre-increment
    task test_table_write_pre;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x7000, TABLAT = 0x34
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h70); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        write_register(16'hFFF5, 8'h34); // TABLAT
        expected_tblptr = 16'h7000;
        expected_tablat = 8'h34;
        
        // Execute TBLWTPRE (MXTBL_WTPRE = 4'hF)
        execute_instruction({4'hF, 12'h000});
        
        // Check memory written at pre-incremented address
        if (imem[16'h7001] !== 16'h0034) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write pre: memory not written at pre-incremented address");
        end
        
        // Check TBLPTR pre-incremented
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write pre: TBLPTR not pre-incremented");
        end
        expected_tblptr = 16'h7001;
        test_count++;
    endtask
    
    // Task: Test table pointer increment
    task test_table_pointer_inc;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x8000
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h80); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        expected_tblptr = 16'h8000;
        imem[16'h8000] = 16'h0000;
        
        // Execute TBLRDINC with TBLPTR increment
        execute_instruction({4'h9, 12'h000});
        
        // Check TBLPTR incremented
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer inc: TBLPTR not incremented");
        end
        expected_tblptr = 16'h8001;
        test_count++;
    endtask
    
    // Task: Test table pointer decrement
    task test_table_pointer_dec;
        logic [7:0] read_data;
        // Setup: TBLPTR = 0x9000
        write_register(16'hFFF6, 8'h00); // TBLPTRL
        write_register(16'hFFF7, 8'h90); // TBLPTRH
        write_register(16'hFFF8, 8'h00); // TBLPTRU
        expected_tblptr = 16'h9000;
        imem[16'h9000] = 16'h0000;
        
        // Execute TBLRDDEC with TBLPTR decrement
        execute_instruction({4'hA, 12'h000});
        
        // Check TBLPTR decremented
        read_register(16'hFFF6, read_data);
        if (read_data !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer dec: TBLPTR not decremented");
        end
        expected_tblptr = 16'h8FFF;
        test_count++;
    endtask
    
endmodule
