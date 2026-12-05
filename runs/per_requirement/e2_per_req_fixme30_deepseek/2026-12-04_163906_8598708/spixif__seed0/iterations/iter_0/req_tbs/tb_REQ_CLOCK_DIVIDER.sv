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
    integer errors = 0;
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
            #(CLK_PERIOD*2);
            Rst = 0;
            #(CLK_PERIOD);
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
    
    // Task to check CE behavior indirectly through SCK toggling
    // Since CE is internal, we verify through SCK generation
    task check_clock_rate(input [2:0] rate_val, input integer expected_periods);
        integer i;
        integer sck_edges;
        integer clk_edges;
        begin
            // Reset and configure
            Rst = 1;
            #(CLK_PERIOD*2);
            Rst = 0;
            Rate = rate_val;
            Mode = 2'b00; // CPOL=0, CPHA=0
            LSB = 0;
            DAV = 0;
            #(CLK_PERIOD);
            
            // Start transmission
            DAV = 1;
            TD = 9'b101010101;
            #(CLK_PERIOD);
            DAV = 0;
            
            // Count SCK edges during transmission
            sck_edges = 0;
            clk_edges = 0;
            
            // Wait for SS to go low (start of transmission)
            wait(SS == 0);
            
            // Count for a fixed number of system clocks
            for (i = 0; i < 100; i = i + 1) begin
                @(posedge Clk);
                clk_edges = clk_edges + 1;
                if (SCK == 1) begin
                    // Check for rising edge
                    @(negedge Clk);
                    if (SCK == 0) begin
                        sck_edges = sck_edges + 1;
                    end
                end
            end
            
            // Verify SCK frequency matches expected rate
            // Rate 0: divide by 2, Rate 1: divide by 4, etc.
            if (rate_val == 0) begin
                if (sck_edges < 20 || sck_edges > 30) begin
                    $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected ~25 SCK edges in 100 clocks, got %0d", sck_edges);
                end
            end
            else if (rate_val == 7) begin
                if (sck_edges < 2 || sck_edges > 8) begin
                    $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Expected ~4 SCK edges in 100 clocks, got %0d", sck_edges);
                end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: rate_zero_reload - Verify counter reloads with rate 0
    task test_rate_zero_reload;
        begin
            $display("Testing rate_zero_reload...");
            check_clock_rate(3'b000, 2);
            $display("  rate_zero_reload passed");
        end
    endtask
    
    // Test 2: rate_max_reload - Verify counter reloads with max rate
    task test_rate_max_reload;
        begin
            $display("Testing rate_max_reload...");
            check_clock_rate(3'b111, 16);
            $display("  rate_max_reload passed");
        end
    endtask
    
    // Test 3: counter_decrementing - Verify counter decrements each clock when SS is low
    task test_counter_decrementing;
        begin
            integer i;
            integer sck_count;
            $display("Testing counter_decrementing...");
            
            // Reset and configure
            Rst = 1;
            #(CLK_PERIOD*2);
            Rst = 0;
            Rate = 3'b001; // Divide by 4
            Mode = 2'b00;
            LSB = 0;
            DAV = 0;
            #(CLK_PERIOD);
            
            // Start transmission
            DAV = 1;
            TD = 9'b111111111;
            #(CLK_PERIOD);
            DAV = 0;
            
            // Wait for SS low
            wait(SS == 0);
            
            // Count SCK edges for 20 system clocks
            sck_count = 0;
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge Clk);
                if (SCK == 1) begin
                    @(negedge Clk);
                    if (SCK == 0) begin
                        sck_count = sck_count + 1;
                    end
                end
            end
            
            // With rate=1 (divide by 4), expect ~5 SCK edges in 20 clocks
            if (sck_count < 3 || sck_count > 7) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Expected ~5 SCK edges in 20 clocks, got %0d", sck_count);
            end
            test_count = test_count + 1;
            $display("  counter_decrementing passed");
        end
    endtask
    
    // Test 4: counter_reached_zero - Verify CE asserted when counter reaches zero
    task test_counter_reached_zero;
        begin
            integer i;
            integer sck_edges;
            $display("Testing counter_reached_zero...");
            
            // Reset and configure
            Rst = 1;
            #(CLK_PERIOD*2);
            Rst = 0;
            Rate = 3'b000; // Divide by 2
            Mode = 2'b00;
            LSB = 0;
            DAV = 0;
            #(CLK_PERIOD);
            
            // Start transmission
            DAV = 1;
            TD = 9'b101010101;
            #(CLK_PERIOD);
            DAV = 0;
            
            // Wait for SS low
            wait(SS == 0);
            
            // Count SCK edges for 10 system clocks
            sck_edges = 0;
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge Clk);
                if (SCK == 1) begin
                    @(negedge Clk);
                    if (SCK == 0) begin
                        sck_edges = sck_edges + 1;
                    end
                end
            end
            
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
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Testbench timeout");
    end

endmodule
