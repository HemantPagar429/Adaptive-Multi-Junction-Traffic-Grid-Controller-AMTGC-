`timescale 1ns/1ps
module ped_arbiter_tb;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 1, req_a = 0, req_b = 0;
    wire grant_a, grant_b;
    reg verification_passed = 0;
    integer i;
    ped_arbiter dut (clk, rst, req_a, req_b, grant_a, grant_b);
    task check_grant;
        input a, b;
        begin
            #1;
            if ({grant_a,grant_b} !== {a,b})
                $fatal(1, "Arbiter grants: expected %b%b got %b%b", a,b,grant_a,grant_b);
        end
    endtask
    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        check_grant(0,0);
        req_a = 1; req_b = 1;
        // Complete only the current winner, then reassert it while the
        // other remains pending: successive contention decisions alternate.
        for (i=0; i<101; i=i+1) begin
            if (i%2 == 0) check_grant(1,0);
            else check_grant(0,1);
            @(negedge clk);
            if (i%2 == 0) req_a = 0;
            else req_b = 0;
            if (i%2 == 0) check_grant(0,1);
            else check_grant(1,0);
            @(negedge clk);
            req_a = 1; req_b = 1;
        end
        verification_passed = 1;
        $display("PASS: 101 alternating contention decisions (round robin).");
        $finish;
    end
    initial #100000 $fatal(1,"Arbiter unit test timeout");
endmodule
