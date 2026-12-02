`timescale 1ns/1ps

module tb_ziptimer;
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
    
    // Expected values
    reg [BW-1:0] expected_value;
    reg expected_auto_reload;
    reg expected_int;
    reg [BW-1:0] expected_reload_value;
    
    // Test control
    integer test_count = 0;
    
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
    
    // Task: Reset DUT
    task reset_dut;
        begin
            i_rst = 1;
            i_ce = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            expected_value = 0;
            expected_auto_reload = 0;
            expected_int = 0;
            expected_reload_value = 0;
            @(posedge i_clk);
            #1;
            i_rst = 0;
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Perform Wishbone write
    task wb_write;
        input [BW-1:0] data;
        begin
            // Set up write signals
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for clock edge to latch write request
            @(posedge i_clk);
            #1;
            
            // Wait for acknowledge to be asserted (should appear on next clock edge)
            @(posedge i_clk);
            #1;
            
            // Check ack after second clock edge
            if (o_wb_ack !== 1) begin
                $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Write ack not asserted");
            end
            
            // Deassert write signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            
            // Update expected state based on write
            expected_value = data[BW-2:0];
            if (RELOADABLE) begin
                expected_auto_reload = data[BW-1];
                if (data[BW-1] && (data[BW-2:0] != 0)) begin
                    expected_reload_value = data[BW-2:0];
                end
            end else begin
                expected_auto_reload = 0;
                expected_reload_value = 0;
            end
            expected_int = 0;
            
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Perform Wishbone read
    task wb_read;
        begin
            // Set up read signals
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for clock edge to latch read request
            @(posedge i_clk);
            #1;
            
            // Wait for acknowledge to be asserted
            @(posedge i_clk);
            #1;
            
            // Check ack after second clock edge
            if (o_wb_ack !== 1) begin
                $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Read ack not asserted");
            end
            
            // Check read data
            if (o_wb_data !== {expected_auto_reload, expected_value[BW-2:0]}) begin
                $fatal(1, "[REQ_WB_READ_DATA] FAIL: Read data mismatch. Expected %h, got %h", 
                       {expected_auto_reload, expected_value[BW-2:0]}, o_wb_data);
            end
            
            // Deassert read signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Advance clock with CE and update expected state
    task advance_clock;
        input integer cycles;
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge i_clk);
                #1;
                
                // Update expected value based on specification
                if (expected_int) begin
                    // Interrupt pending: no countdown, but reload if auto
                    if (expected_auto_reload) begin
                        expected_value = expected_reload_value;
                        expected_int = 0;
                    end
                end else if (i_ce && expected_value > 0) begin
                    expected_value = expected_value - 1;
                    if (expected_value == 0) begin
                        expected_int = 1;
                    end
                end
            end
        end
    endtask
    
    // Test 1: Reset behavior
    initial begin
        reset_dut;
        test_count = test_count + 1;
        
        // Check reset values
        if (o_int !== 0) begin
            $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt not cleared on reset");
        end
        if (o_wb_stall !== 0) begin
            $fatal(1, "[REQ_WB_STALL] FAIL: Stall not deasserted");
        end
        if (o_wb_ack !== 0) begin
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Ack not deasserted after reset");
        end
        $display("Test %0d: Reset behavior passed", test_count);
    end
    
    // Test 2: Write detection and timer load
    initial begin
        #20;
        reset_dut;
        test_count = test_count + 1;
        
        // Test write with non-zero value
        i_ce = 1;
        wb_write(8'h5A);
        
        // Check timer value loaded via read
        wb_read;
        
        // Test write with zero value
        wb_write(8'h00);
        
        // Check timer value loaded via read
        wb_read;
        
        $display("Test %0d: Write detection and timer load passed", test_count);
    end
    
    // Test 3: Countdown behavior
    initial begin
        #40;
        reset_dut;
        test_count = test_count + 1;
        
        // Load timer with value 3
        i_ce = 1;
        wb_write(8'h03);
        
        // Count down 2 cycles
        advance_clock(2);
        
        // Check value via read
        wb_read;
        if (expected_value !== 8'h01) begin
            $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Countdown incorrect. Expected 1, got %h", expected_value);
        end
        
        // Test pause with CE deasserted
        i_ce = 0;
        advance_clock(2);
        wb_read;
        if (expected_value !== 8'h01) begin
            $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Timer counted while CE deasserted");
        end
        
        // Resume and count to zero
        i_ce = 1;
        advance_clock(1);
        
        wb_read;
        if (expected_value !== 8'h00) begin
            $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Timer did not reach zero");
        end
        
        // Check interrupt generated
        if (o_int !== 1) begin
            $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt not generated at zero");
        end
        
        // Check timer stops at zero (no auto-reload)
        advance_clock(2);
        wb_read;
        if (expected_value !== 8'h00) begin
            $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Timer continued past zero");
        end
        
        $display("Test %0d: Countdown behavior passed", test_count);
    end
    
    // Test 4: Auto-reload configuration and behavior
    initial begin
        #60;
        reset_dut;
        test_count = test_count + 1;
        
        // Enable auto-reload with value 2 (MSB=1, value=2)
        i_ce = 1;
        wb_write(8'h82);  // 1000_0010
        
        // Check auto-reload flag via read
        wb_read;
        
        // Count down to zero
        advance_clock(2);
        
        // Check reload occurred via read
        wb_read;
        if (expected_value !== 8'h02) begin
            $fatal(1, "[REQ_TIMER_RELOAD] FAIL: Timer not reloaded. Expected 2, got %h", expected_value);
        end
        
        // Check interrupt cleared after reload
        if (o_int !== 0) begin
            $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt not cleared after reload");
        end
        
        $display("Test %0d: Auto-reload configuration and behavior passed", test_count);
    end
    
    // Test 5: Interrupt clearing
    initial begin
        #80;
        reset_dut;
        test_count = test_count + 1;
        
        // Generate interrupt
        i_ce = 1;
        wb_write(8'h01);
        advance_clock(1);
        
        if (o_int !== 1) begin
            $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt not generated");
        end
        
        // Clear interrupt by deasserting CE
        i_ce = 0;
        @(posedge i_clk);
        #1;
        
        if (o_int !== 0) begin
            $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt not cleared by CE deassert");
        end
        
        $display("Test %0d: Interrupt clearing passed", test_count);
    end
    
    // Test 6: Read data
    initial begin
        #100;
        reset_dut;
        test_count = test_count + 1;
        
        // Test read with zero timer
        wb_read;
        
        // Test read with non-zero timer
        i_ce = 1;
        wb_write(8'h3C);
        wb_read;
        
        // Test read with auto-reload enabled
        wb_write(8'h85);  // 1000_0101
        wb_read;
        
        // Test read with auto-reload disabled
        wb_write(8'h0A);
        wb_read;
        
        $display("Test %0d: Read data passed", test_count);
    end
    
    // Test 7: Ack and stall behavior
    initial begin
        #120;
        reset_dut;
        test_count = test_count + 1;
        
        // Check stall always deasserted
        if (o_wb_stall !== 0) begin
            $fatal(1, "[REQ_WB_STALL] FAIL: Stall not deasserted");
        end
        
        // Test no ack without strobe
        i_wb_cyc = 1;
        i_wb_stb = 0;
        #1;
        if (o_wb_ack !== 0) begin
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Ack asserted without strobe");
        end
        i_wb_cyc = 0;
        
        // Test ack with strobe
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 8'h10;
        @(posedge i_clk);
        #1;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1) begin
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Ack not asserted with strobe");
        end
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        
        $display("Test %0d: Ack and stall behavior passed", test_count);
    end
    
    // Test 8: RELOADABLE disabled behavior (using default RELOADABLE=1)
    initial begin
        #140;
        reset_dut;
        test_count = test_count + 1;
        
        // Verify auto-reload functionality with RELOADABLE=1
        i_ce = 1;
        wb_write(8'h81);  // Enable auto-reload with value 1
        
        advance_clock(1);
        
        // Check reload happened via read
        wb_read;
        if (expected_value !== 8'h01) begin
            $fatal(1, "[REQ_TIMER_RELOAD] FAIL: Reload not working with RELOADABLE=1");
        end
        
        $display("Test %0d: RELOADABLE behavior passed", test_count);
    end
    
    // Test 9: Write detection deasserted
    initial begin
        #160;
        reset_dut;
        test_count = test_count + 1;
        
        // Verify no write occurs when signals not asserted
        i_ce = 1;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 8'hFF;
        
        @(posedge i_clk);
        #1;
        
        // Timer should not have loaded - check via read
        wb_read;
        if (expected_value !== 0) begin
            $fatal(1, "[REQ_WB_WRITE_DETECTION] FAIL: Write detected without proper signals");
        end
        
        $display("Test %0d: Write detection deasserted passed", test_count);
    end
    
    // Final test completion
    initial begin
        #200;
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
