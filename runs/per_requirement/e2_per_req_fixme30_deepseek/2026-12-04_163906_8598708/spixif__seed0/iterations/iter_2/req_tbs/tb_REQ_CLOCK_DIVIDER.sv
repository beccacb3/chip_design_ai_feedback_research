`timescale 1ns/1ps

module tb_REQ_CLOCK_DIVIDER;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to initialize signals
    task initialize;
        begin
            Rst = 1;
            Clk = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            #(CLK_PERIOD*3);
            Rst = 0;
            #(CLK_PERIOD*2);
        end
    endtask
    
    // Task to wait for a specific number of clock edges
    task wait_clocks(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
            end
        end
    endtask
    
    // Task to count SCK edges over a given number of system clocks
    task count_sck_edges(input integer num_clocks, output integer edge_count);
        integer i;
        reg prev_sck;
        begin
            edge_count = 0;
            prev_sck = SCK;
            for (i = 0; i < num_clocks; i = i + 1) begin
                @(posedge Clk);
                #1; // Small delay to avoid race
                if (SCK !== prev_sck) begin
                    edge_count = edge_count + 1;
                end
                prev_sck = SCK;
            end
        end
    endtask
    
    // Task to start a transmission and wait for SS to go low
    task start_transmission(input [2:0] rate_val);
        integer timeout_count;
        begin
            // Reset and configure
            Rst = 1;
            #(CLK_PERIOD*3);
            Rst = 0;
            Rate = rate_val;
            Mode = 2'b00; // CPOL=0, CPHA=0
            LSB = 0;
            DAV = 0;
            #(CLK_PERIOD*2);
            
            // Start transmission - hold DAV high for multiple clocks
            @(negedge Clk);
            DAV = 1;
            TD = 9'b101010101;
            #(CLK_PERIOD*3); // Hold DAV high for 3 clock periods
            DAV = 0;
            
            // Wait for SS to go low with timeout
            timeout_count = 0;
            while (SS !== 0 && timeout_count < 100) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
            end
            
            if (SS !== 0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SS never asserted low");
            end
            
            #(CLK_PERIOD); // Allow module to settle
        end
    endtask
    
    // Test 1: rate_zero_reload - Verify counter reloads with rate 0
    task test_rate_zero_reload;
        integer sck_edges;
        begin
            $display("Testing rate_zero_reload...");
            start_transmission(3'b000);
            
            // Count SCK edges for 100 system clocks
            count_sck_edges(100, sck_edges);
            
            // With rate=0 (divide by 2), expect ~50 SCK edges in 100 clocks
            if (sck_edges < 40 || sck_edges > 60) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected ~50 SCK edges in 100 clocks, got %0d", sck_edges);
            end
            test_count = test_count + 1;
            $display("  rate_zero_reload passed");
        end
    endtask
    
    // Test 2: rate_max_reload - Verify counter reloads with max rate
    task test_rate_max_reload;
        integer sck_edges;
        begin
            $display("Testing rate_max_reload...");
            start_transmission(3'b111);
            
            // Count SCK edges for 100 system clocks
            count_sck_edges(100, sck_edges);
            
            // With rate=7 (divide by 128), expect ~1 SCK edge in 100 clocks
            if (sck_edges < 0 || sck_edges > 3) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Expected ~1 SCK edge in 100 clocks, got %0d", sck_edges);
            end
            test_count = test_count + 1;
            $display("  rate_max_reload passed");
        end
    endtask
    
    // Test 3: counter_decrementing - Verify counter decrements each clock when SS is low
    task test_counter_decrementing;
        integer sck_edges;
        begin
            $display("Testing counter_decrementing...");
            start_transmission(3'b001); // Divide by 4
            
            // Count SCK edges for 20 system clocks
            count_sck_edges(20, sck_edges);
            
            // With rate=1 (divide by 4), expect ~10 SCK edges in 20 clocks
            if (sck_edges < 6 || sck_edges > 14) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Expected ~10 SCK edges in 20 clocks, got %0d", sck_edges);
            end
            test_count = test_count + 1;
            $display("  counter_decrementing passed");
        end
    endtask
    
    // Test 4: counter_reached_zero - Verify CE asserted when counter reaches zero
    task test_counter_reached_zero;
        integer sck_edges;
        begin
            $display("Testing counter_reached_zero...");
            start_transmission(3'b000); // Divide by 2
            
            // Count SCK edges for 10 system clocks
            count_sck_edges(10, sck_edges);
            
            // With rate=0 (divide by 2), expect ~5 SCK edges in 10 clocks
            if (sck_edges < 3 || sck_edges > 7) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Expected ~5 SCK edges in 10 clocks, got %0d", sck_edges);
            end
            test_count = test_count + 1;
            $display("  counter_reached_zero passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        initialize();
        
        // Run all tests
        test_rate_zero_reload();
        test_rate_max_reload();
        test_counter_decrementing();
        test_counter_reached_zero();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_DIVIDER]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Testbench timeout");
    end

endmodule
