module tb_REQ_AUTO_RELOAD_CONFIG;
    parameter BW = 8;
    parameter VW = BW-1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    reg i_clk = 0;
    reg i_rst = 1;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer test_count = 0;
    reg [BW-1:0] expected_reload;
    reg expected_auto_reload;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task to perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Write operation did not get acknowledged");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Read operation did not get acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task to check auto_reload configuration
    task check_auto_reload_config(input [BW-1:0] written_data, input [BW-1:0] expected_reload_val, input expected_auto_reload_val);
        reg [BW-1:0] read_data;
        begin
            // Perform write
            wb_write(written_data);
            
            // Read back and check
            wb_read(read_data);
            
            // Check auto_reload flag (MSB)
            if (read_data[BW-1] !== expected_auto_reload_val) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag mismatch. Expected %0d, got %0d", 
                       expected_auto_reload_val, read_data[BW-1]);
            end
            
            // Check reload value (lower bits)
            if (read_data[BW-2:0] !== expected_reload_val[BW-2:0]) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value mismatch. Expected %0d, got %0d", 
                       expected_reload_val[BW-2:0], read_data[BW-2:0]);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenario: reload_enabled_write
    task test_reload_enabled_write();
        begin
            $display("Testing reload_enabled_write scenario...");
            
            // Test 1: Write with auto-reload enabled and non-zero timer value
            // MSB=1 (auto-reload enabled), lower bits = 0x2A (non-zero)
            check_auto_reload_config(8'hAA, 8'h2A, 1'b1);
            
            // Test 2: Write with auto-reload enabled and zero timer value
            // MSB=1, lower bits = 0x00 (zero)
            check_auto_reload_config(8'h80, 8'h00, 1'b1);
            
            // Test 3: Write with auto-reload enabled and max timer value
            // MSB=1, lower bits = 0x7F (max)
            check_auto_reload_config(8'hFF, 8'h7F, 1'b1);
            
            // Test 4: Write with auto-reload disabled but non-zero value
            // MSB=0, lower bits = 0x3C
            check_auto_reload_config(8'h3C, 8'h3C, 1'b0);
            
            // Test 5: Write with auto-reload disabled and zero value
            // MSB=0, lower bits = 0x00
            check_auto_reload_config(8'h00, 8'h00, 1'b0);
            
            // Test 6: Write with auto-reload enabled, then disabled
            // First enable with value
            check_auto_reload_config(8'hA5, 8'h25, 1'b1);
            // Then disable with different value
            check_auto_reload_config(8'h4A, 8'h4A, 1'b0);
            
            // Test 7: Write with auto-reload enabled, then enabled again with different value
            check_auto_reload_config(8'hB3, 8'h33, 1'b1);
            check_auto_reload_config(8'hC6, 8'h46, 1'b1);
        end
    endtask
    
    // Test scenario: reload_disabled_write (RELOADABLE=0)
    task test_reload_disabled_write();
        begin
            $display("Testing reload_disabled_write scenario...");
            
            // Test 1: Write with MSB=1 (would enable auto-reload if RELOADABLE=1)
            // But since RELOADABLE=0, auto-reload should be permanently disabled
            check_auto_reload_config(8'hA5, 8'h00, 1'b0);
            
            // Test 2: Write with MSB=0
            check_auto_reload_config(8'h3C, 8'h00, 1'b0);
            
            // Test 3: Write with all ones
            check_auto_reload_config(8'hFF, 8'h00, 1'b0);
            
            // Test 4: Write with all zeros
            check_auto_reload_config(8'h00, 8'h00, 1'b0);
        end
    endtask
    
    // Initial reset sequence
    task reset_dut();
        begin
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset DUT
        reset_dut();
        
        // Run tests based on RELOADABLE parameter
        if (RELOADABLE == 1) begin
            test_reload_enabled_write();
        end else begin
            test_reload_disabled_write();
        end
        
        // Check stall signal is always 0
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Stall signal should always be 0");
        end
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Testbench timeout");
    end
    
endmodule
